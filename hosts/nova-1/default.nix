{
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/services/cloudflared.nix
    ../../modules/services/immich.nix
    ../../modules/services/nas-storage.nix
    ../../modules/services/tangled-knot.nix
  ];

  networking = {
    hostName = "nova-1";
    useNetworkd = true;
    useDHCP = false;
  };

  systemd.network = {
    enable = true;
    networks."10-lan" = {
      matchConfig.Name = "end* en* eth*";
      address = [ "192.168.2.144/24" ];
      gateway = [ "192.168.2.1" ];
      dns = [ "192.168.2.1" ];
      networkConfig = {
        IPv6AcceptRA = true;
      };
    };
  };

  system.stateVersion = "26.11";
}
