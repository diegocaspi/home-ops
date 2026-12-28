{
  config,
  lib,
  pkgs,
  ...
}:

let
  t3Code = pkgs.callPackage ../../packages/t3-code.nix { };
  t3Port = 3773;
in
{
  # Required so unpatched Node SEA (`t3`), bundled native addons (`node-pty`,
  # `koffi`, etc.), and coding agent CLIs spawned by T3 run cleanly on NixOS.
  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
      stdenv.cc.cc.lib
      zlib
      openssl
    ];
  };

  environment.systemPackages = [
    t3Code
  ];

  systemd.services.t3-code = {
    description = "T3 Code headless server over Tailscale Serve";
    after = [
      "network-online.target"
      "tailscaled.service"
      "tailscaled-autoconnect.service"
    ];
    wants = [
      "network-online.target"
      "tailscaled.service"
    ];
    wantedBy = [ "multi-user.target" ];

    path = [
      t3Code
      config.services.tailscale.package
      pkgs.bash
      pkgs.coreutils
      pkgs.git
      pkgs.openssh
      pkgs.ripgrep
      pkgs.fd
      pkgs.nix
      "/run/current-system/sw"
    ];

    environment = {
      HOME = "/home/diegocaspi";
      T3CODE_HOME = "/home/diegocaspi/.t3";
      T3CODE_CLI_PATH = "${t3Code}/bin/t3";
    };

    serviceConfig = {
      Type = "simple";
      User = "diegocaspi";
      Group = "users";
      WorkingDirectory = "/home/diegocaspi";
      ExecStartPre = "${lib.getExe config.services.tailscale.package} wait";
      ExecStart = lib.escapeShellArgs [
        "${t3Code}/bin/t3"
        "serve"
        "--host"
        "127.0.0.1"
        "--port"
        (toString t3Port)
        "--no-browser"
        "--tailscale-serve"
        "--tailscale-serve-port"
        (toString t3Port)
      ];
      Restart = "on-failure";
      RestartSec = 5;
      OOMScoreAdjust = -500;
    };
  };
}
