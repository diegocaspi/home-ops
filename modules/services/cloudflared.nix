{
  config,
  pkgs,
  ...
}:

let
  tunnelId = "9f2639f7-b0ba-4e76-8f70-2a758e667f78";
in
{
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
      # Add declarative ingress routes here as services are deployed, e.g.:
      # ingress."app.dcaspi.dev" = "http://127.0.0.1:8080";
      ingress = { };
    };
  };
}
