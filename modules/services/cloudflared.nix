{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.homelab.ingress;
  tunnelId = "9f2639f7-b0ba-4e76-8f70-2a758e667f78";
  portStr = toString cfg.listenPort;

  normalizeRoute =
    route:
    if builtins.isString route then
      {
        upstream = route;
        extraConfig = "";
      }
    else
      route;

  normalizedRoutes = lib.mapAttrs (_: normalizeRoute) cfg.routes;
  desiredHosts = builtins.sort builtins.lessThan (builtins.attrNames normalizedRoutes);
  desiredHostsFile = pkgs.writeText "cloudflare-dns-hosts.json" (builtins.toJSON desiredHosts);

  dnsSyncScript = pkgs.writers.writePython3 "cloudflared-dns-sync" { } ''
    import json
    import os
    import pathlib
    import sys
    import urllib.error
    import urllib.parse
    import urllib.request

    MANAGED_COMMENT = "managed-by:home-ops"


    def read_cred(name: str) -> str:
        cred_dir = pathlib.Path(os.environ["CREDENTIALS_DIRECTORY"])
        return (cred_dir / name).read_text().strip()


    def cf_request(token: str, method: str, path: str, payload=None):
        data = json.dumps(payload).encode("utf-8") if payload is not None else None
        req = urllib.request.Request(
            f"https://api.cloudflare.com/client/v4{path}",
            data=data,
            method=method,
            headers={
                "Authorization": f"Bearer {token}",
                "Content-Type": "application/json",
            },
        )
        try:
            with urllib.request.urlopen(req, timeout=20) as resp:
                body = json.loads(resp.read().decode("utf-8"))
        except urllib.error.HTTPError as exc:
            err_body = exc.read().decode("utf-8", "replace")
            raise RuntimeError(
                f"Cloudflare API {method} {path} failed ({exc.code}): {err_body}"
            ) from exc
        if not body.get("success"):
            raise RuntimeError(
                f"Cloudflare API {method} {path} error: {body.get('errors')}"
            )
        return body


    def list_all_dns_records(token: str, zone_id: str):
        records = []
        page = 1
        while True:
            query = urllib.parse.urlencode({"page": page, "per_page": 100})
            path = f"/zones/{zone_id}/dns_records?{query}"
            body = cf_request(token, "GET", path)
            records.extend(body.get("result") or [])
            info = body.get("result_info") or {}
            if page >= int(info.get("total_pages") or 1):
                break
            page += 1
        return records


    def main():
        hosts_path = pathlib.Path(sys.argv[1])
        raw_hosts = json.loads(hosts_path.read_text())
        desired_hosts = sorted({h.lower().rstrip(".") for h in raw_hosts})

        zone_id = read_cred("zone_id")
        token = read_cred("dns_api_token")
        tunnel_id = read_cred("tunnel_id")
        target = f"{tunnel_id}.cfargotunnel.com"

        existing = list_all_dns_records(token, zone_id)
        by_name_cname = {
            rec["name"].lower(): rec
            for rec in existing
            if rec.get("type") == "CNAME"
        }

        desired_set = set(desired_hosts)
        created = updated = deleted = unchanged = 0

        for host in desired_hosts:
            payload = {
                "type": "CNAME",
                "name": host,
                "content": target,
                "proxied": True,
                "ttl": 1,
                "comment": MANAGED_COMMENT,
            }
            rec = by_name_cname.get(host)
            if rec is None:
                cf_request(token, "POST", f"/zones/{zone_id}/dns_records", payload)
                print(f"CREATED  CNAME {host} -> {target}")
                created += 1
            elif (
                rec.get("content", "").lower() != target.lower()
                or not rec.get("proxied")
                or rec.get("comment") != MANAGED_COMMENT
            ):
                rec_path = f"/zones/{zone_id}/dns_records/{rec['id']}"
                cf_request(token, "PUT", rec_path, payload)
                print(f"UPDATED  CNAME {host} -> {target}")
                updated += 1
            else:
                unchanged += 1

        for rec in existing:
            if (
                rec.get("type") == "CNAME"
                and rec.get("comment") == MANAGED_COMMENT
                and rec["name"].lower() not in desired_set
            ):
                rec_path = f"/zones/{zone_id}/dns_records/{rec['id']}"
                cf_request(token, "DELETE", rec_path)
                print(f"DELETED  CNAME {rec['name']}")
                deleted += 1

        print(
            f"DNS sync complete: desired={len(desired_hosts)} "
            f"created={created} updated={updated} "
            f"deleted={deleted} unchanged={unchanged}"
        )


    if __name__ == "__main__":
        main()
  '';
in
{
  options.services.homelab.ingress = {
    listenPort = lib.mkOption {
      type = lib.types.port;
      default = 8080;
      description = "Loopback HTTP port where local Caddy listens for Cloudflare Tunnel traffic.";
    };

    routes = lib.mkOption {
      default = { };
      description = ''
        Declarative map of public hostnames to local upstream services.
        Each entry configures both a local Caddy reverse-proxy vhost and a
        proxied Cloudflare DNS CNAME pointing to the tunnel.
      '';
      example = lib.literalExpression ''
        {
          "app.dcaspi.dev" = "http://127.0.0.1:3000";
          "api.dcaspi.dev" = {
            upstream = "http://127.0.0.1:4000";
            extraConfig = "encode gzip";
          };
        }
      '';
      type = lib.types.attrsOf (
        lib.types.either lib.types.str (
          lib.types.submodule {
            options = {
              upstream = lib.mkOption {
                type = lib.types.nullOr lib.types.str;
                default = null;
                description = "Upstream address passed to Caddy reverse_proxy (e.g. http://127.0.0.1:3000).";
              };
              extraConfig = lib.mkOption {
                type = lib.types.lines;
                default = "";
                description = "Optional extra Caddyfile directives inside this virtual host.";
              };
            };
          }
        )
      );
    };
  };

  config = {
    environment.systemPackages = [
      pkgs.cloudflared
    ];

    sops.secrets = {
      "cloudflared/account_tag" = {
        sopsFile = ../../secrets/cloudflared.sops.yaml;
        key = "account_tag";
      };
      "cloudflared/tunnel_id" = {
        sopsFile = ../../secrets/cloudflared.sops.yaml;
        key = "tunnel_id";
      };
      "cloudflared/tunnel_secret" = {
        sopsFile = ../../secrets/cloudflared.sops.yaml;
        key = "tunnel_secret";
      };
      "cloudflared/zone_id" = {
        sopsFile = ../../secrets/cloudflared.sops.yaml;
        key = "zone_id";
      };
      "cloudflared/dns_api_token" = {
        sopsFile = ../../secrets/cloudflared.sops.yaml;
        key = "dns_api_token";
      };
    };

    sops.templates."cloudflared-credentials.json" = {
      mode = "0400";
      restartUnits = [ "cloudflared-tunnel-${tunnelId}.service" ];
      content = builtins.toJSON {
        AccountTag = config.sops.placeholder."cloudflared/account_tag";
        TunnelID = config.sops.placeholder."cloudflared/tunnel_id";
        TunnelSecret = config.sops.placeholder."cloudflared/tunnel_secret";
      };
    };

    services.cloudflared = {
      enable = true;
      tunnels.${tunnelId} = {
        credentialsFile = config.sops.templates."cloudflared-credentials.json".path;
        default = "http_status:404";
      };
    };

    # Local loopback-only reverse proxy fed by Cloudflare Tunnel (TLS terminated at Cloudflare)
    services.caddy = {
      enable = true;
      globalConfig = ''
        auto_https off
        servers {
          protocols h1 h2c
        }
      '';
      virtualHosts =
        (lib.mapAttrs' (
          host: route:
          lib.nameValuePair "http://${host}:${portStr}" {
            extraConfig = ''
              bind 127.0.0.1
              ${lib.optionalString (route.upstream != null) "reverse_proxy ${route.upstream}"}
              ${route.extraConfig}
            '';
          }
        ) normalizedRoutes)
        // {
          "http://:${portStr}".extraConfig = ''
            bind 127.0.0.1
            respond 404
          '';
        };
    };

    # Declaratively syncs proxied Cloudflare DNS CNAMEs for all declared ingress routes
    systemd.services.cloudflared-dns-sync = {
      description = "Sync declarative homelab ingress routes to Cloudflare DNS";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      restartTriggers = [ desiredHostsFile ];

      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        DynamicUser = true;
        LoadCredential = [
          "zone_id:${config.sops.secrets."cloudflared/zone_id".path}"
          "dns_api_token:${config.sops.secrets."cloudflared/dns_api_token".path}"
          "tunnel_id:${config.sops.secrets."cloudflared/tunnel_id".path}"
        ];
        ExecStart = "${dnsSyncScript} ${desiredHostsFile}";
        Restart = "on-failure";
        RestartSec = 10;
      };
    };
  };
}
