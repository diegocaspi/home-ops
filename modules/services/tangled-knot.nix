{
  config,
  lib,
  pkgs,
  ...
}:

{
  sops.secrets."tangled/master_key" = {
    sopsFile = ../../secrets/tangled.sops.yaml;
    key = "master_key";
  };

  sops.templates."knot.env" = {
    mode = "0400";
    restartUnits = [ "knot-rs.service" ];
    content = ''
      KNOT_MASTER_KEY=${config.sops.placeholder."tangled/master_key"}
    '';
  };

  services.tangled.knot-rs = {
    enable = true;
    environmentFile = config.sops.templates."knot.env".path;
    settings = {
      server = {
        hostname = "knot.dcaspi.dev";
        admins = [ "did:plc:ufmvrmlr5himyumme5nfgqnq" ];
        listen_addr = "127.0.0.1:5555";
        ssh_listen_addr = "[::]:2222";
      };
      # Nix's libgit2 flake fetcher requires sha1 object format
      git.object_format = "sha1";
      atproto.plc_directory = "https://plc.directory";
      lfs.store_path = "/mnt/nas/tangled/lfs";
      contact.email = "diego.caspi@proton.me";
      xrpc = {
        trusted_proxy_header = "cf-connecting-ip";
        trusted_proxies = [
          "127.0.0.1"
          "::1"
        ];
      };
    };
  };

  # Ensure the TrueNAS NFSv4 LFS share is mounted and owned by `knot:knot`
  # before knot-rs enters its PrivateMounts namespace.
  systemd.services.knot-rs = {
    unitConfig.RequiresMountsFor = [ "/mnt/nas/tangled/lfs" ];
    serviceConfig.ExecStartPre = lib.mkBefore [
      "+${pkgs.coreutils}/bin/chown knot:knot /mnt/nas/tangled/lfs"
    ];
  };

  # Expose knot HTTP/XRPC/Smart-HTTP/LFS via Caddy + Cloudflare Tunnel + DNS sync
  services.homelab.ingress.routes."knot.dcaspi.dev" = "http://127.0.0.1:5555";

  # Hourly backup of local NVMe knot state (repos, sealed-keys, ssh_host_key)
  # to TrueNAS ZFS (which runs daily 30-day snapshots via OpenTofu).
  systemd.services.knot-backup = {
    description = "Sync Tangled Knot local NVMe state to TrueNAS backup dataset";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    unitConfig.RequiresMountsFor = [ "/mnt/nas/tangled/backup" ];

    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe pkgs.rsync} -aH --delete /var/lib/knot/ /mnt/nas/tangled/backup/state/";
    };
  };

  systemd.timers.knot-backup = {
    description = "Hourly backup timer for Tangled Knot state";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "hourly";
      Persistent = true;
      RandomizedDelaySec = "5m";
    };
  };
}
