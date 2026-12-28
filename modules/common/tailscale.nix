{
  config,
  ...
}:

{
  sops.secrets.tailscale_auth_key = {
    sopsFile = ../../secrets/tailscale.sops.yaml;
  };

  services.tailscale = {
    enable = true;
    openFirewall = true;
    authKeyFile = config.sops.secrets.tailscale_auth_key.path;
    authKeyParameters = {
      ephemeral = false;
      preauthorized = true;
    };
    extraUpFlags = [
      "--advertise-tags=tag:homelab"
      "--ssh"
    ];
    extraSetFlags = [
      "--ssh"
      "--operator=diegocaspi"
    ];
  };

  networking.firewall = {
    trustedInterfaces = [ config.services.tailscale.interfaceName ];
    checkReversePath = "loose";
  };
}
