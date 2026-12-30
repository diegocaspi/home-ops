{
  ...
}:

{
  # Match existing UID/GID 3000 ownership on TrueNAS main/media/immich_library
  users.users.immich.uid = 3000;
  users.groups.immich.gid = 3000;

  services.immich = {
    enable = true;
    # Listen on all interfaces with firewall closed on LAN:
    # - 127.0.0.1:2283 is served by Caddy -> Cloudflare Tunnel (photos.dcaspi.dev)
    # - tailscale0:2283 is reachable directly over Tailscale for large uploads
    host = "0.0.0.0";
    port = 2283;
    openFirewall = false;
    mediaLocation = "/mnt/nas/immich";

    database.enable = true;
    redis.enable = true;
    machine-learning.enable = true;
  };

  # Ensure the TrueNAS NFSv4 media share is mounted before immich-server enters
  # its PrivateMounts namespace.
  systemd.services.immich-server.unitConfig.RequiresMountsFor = [ "/mnt/nas/immich" ];

  # Expose publicly via Caddy + Cloudflare Tunnel + automatic Cloudflare CNAME
  services.homelab.ingress.routes."photos.dcaspi.dev" = "http://127.0.0.1:2283";
}
