{
  nixpkgs-unstable,
  pkgs,
  ...
}:

let
  pkgsUnstable = nixpkgs-unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  # Use the matching Immich v4.x NixOS module + package from nixos-unstable
  disabledModules = [ "services/web-apps/immich.nix" ];
  imports = [ "${nixpkgs-unstable}/nixos/modules/services/web-apps/immich.nix" ];

  # Match existing UID/GID 3000 ownership on TrueNAS main/media/immich_library
  users.users.immich.uid = 3000;
  users.groups.immich.gid = 3000;

  services.immich = {
    enable = true;
    package = pkgsUnstable.immich;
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

  # Allow direct LAN access to Immich (port 2283) from both home VLANs
  # (home: 192.168.1.0/24, home-administration: 192.168.2.0/24).
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp -s 192.168.1.0/24 --dport 2283 -j nixos-fw-accept
    iptables -A nixos-fw -p tcp -s 192.168.2.0/24 --dport 2283 -j nixos-fw-accept
  '';

  # Expose publicly via Caddy + Cloudflare Tunnel + automatic Cloudflare CNAME
  services.homelab.ingress.routes."photos.dcaspi.dev" = "http://127.0.0.1:2283";
}
