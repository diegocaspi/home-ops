{
  config,
  lib,
  pkgs,
  ...
}:

{
  environment.systemPackages = [
    pkgs.gh
  ];

  sops.secrets.gh_token = {
    sopsFile = ../../secrets/github.sops.yaml;
  };

  # Ensure user config directories stay owned by diegocaspi:users
  systemd.tmpfiles.rules = [
    "d /home/diegocaspi/.config 0755 diegocaspi users -"
    "d /home/diegocaspi/.config/gh 0700 diegocaspi users -"
  ];

  # Declaratively populate ~/.config/gh/hosts.yml from the SOPS-encrypted PAT
  sops.templates."gh-hosts.yml" = {
    path = "/home/diegocaspi/.config/gh/hosts.yml";
    owner = "diegocaspi";
    group = "users";
    mode = "0600";
    content = ''
      github.com:
        git_protocol: https
        user: diegocaspi
        oauth_token: ${config.sops.placeholder.gh_token}
    '';
  };

  programs.git.config = {
    user = {
      name = "Diego Caspi";
      email = "diego.caspi@proton.me";
    };
    credential."https://github.com".helper = [
      ""
      "!${lib.getExe pkgs.gh} auth git-credential"
    ];
    credential."https://gist.github.com".helper = [
      ""
      "!${lib.getExe pkgs.gh} auth git-credential"
    ];
  };
}
