{
  pkgs,
  tangled,
  ...
}:

let
  tangledCli = tangled.packages.${pkgs.stdenv.hostPlatform.system}.cli;
in
{
  environment.systemPackages = [
    tangledCli
  ];

  # Ensure user config/state directories exist with diegocaspi ownership
  systemd.tmpfiles.rules = [
    "d /home/diegocaspi/.config/tangled 0700 diegocaspi users -"
  ];
}
