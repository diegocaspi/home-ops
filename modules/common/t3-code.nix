{
  config,
  lib,
  pkgs,
  tangled,
  ...
}:

let
  t3Code = pkgs.callPackage ../../packages/t3-code.nix { };
  tangledCli = tangled.packages.${pkgs.stdenv.hostPlatform.system}.cli;
  tailscaleBin = lib.getExe config.services.tailscale.package;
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
    description = "T3 Code headless server";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];

    path = [
      t3Code
      config.services.tailscale.package
      pkgs.bash
      pkgs.coreutils
      pkgs.gh
      pkgs.git
      pkgs.openssh
      pkgs.ripgrep
      pkgs.fd
      pkgs.nix
      tangledCli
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
      ExecStart = lib.escapeShellArgs [
        "${t3Code}/bin/t3"
        "serve"
        "--host"
        "127.0.0.1"
        "--port"
        (toString t3Port)
        "--no-browser"
      ];
      Restart = "on-failure";
      RestartSec = 5;
      OOMScoreAdjust = -500;
    };
  };

  # Tailscale requires root to modify Serve config when Unix-socket rules
  # (such as Rex's) are present; manage port 3773 in a dedicated unit just like
  # rex-tailscale-serve.service.
  systemd.services.t3-code-tailscale-serve = {
    description = "T3 Code Tailscale Serve";
    after = [
      "tailscaled.service"
      "t3-code.service"
    ];
    requires = [
      "tailscaled.service"
      "t3-code.service"
    ];
    wantedBy = [ "multi-user.target" ];

    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStartPre = lib.escapeShellArgs [
        tailscaleBin
        "wait"
      ];
      ExecStart = lib.escapeShellArgs [
        tailscaleBin
        "serve"
        "--bg"
        "--https=${toString t3Port}"
        "http://127.0.0.1:${toString t3Port}"
      ];
      ExecStop = lib.escapeShellArgs [
        tailscaleBin
        "serve"
        "--https=${toString t3Port}"
        "off"
      ];
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
