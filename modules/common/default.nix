{
  pkgs,
  ...
}:

{
  imports = [
    ./github.nix
    ./rex.nix
    ./shell.nix
    ./sops.nix
    ./t3-code.nix
    ./tailscale.nix
    ./tangled-cli.nix
  ];

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      auto-optimise-store = true;
      trusted-users = [
        "root"
        "@wheel"
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 30d";
    };
  };

  time.timeZone = "Europe/Rome";
  i18n.defaultLocale = "en_US.UTF-8";

  users.mutableUsers = false;
  users.users.diegocaspi = {
    isNormalUser = true;
    description = "Diego Caspi";
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      # ~/.ssh/gh_personal.pub (1Password SSH Agent)
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMBBK0ohEvPaS1fkU6rJ5v0IXtjPLYCP78fdFM/4OJg0"
      # ~/.ssh/id_rsa.pub
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAACAQCx8tAatVY7alGyY5Rot0ovC55wtbNhAalWS+GcIS3e/qRNKrI/HYxRqqNcQQcthn387BEvLb6g9bbfBMxB5xU1U0hkj1DYO3oLBmBj3bGxKattrWCcDlntfZlkYTtDC+4JiH1VyRCrnBbnBbZjEebgBa4B36tt3GiGWbqBYhFWdw0Vc17CFQ1201KmXpkjAlBb9xQpvuHP0AdYJ758c+kmpSanLyV36k7HxuRZapkdG2jhVxLu7biOgiIQ8dlJMxXmur2q8dUE/RmoYp0ptcKFUdp40eYALRFiEvHUepuld/pT9z7ud0+0W6zx6k8OnAi8b+m5BKwLLki7cXFrG4nHUfwhY9sbsDospGobpNjdCZs63nT0EKSmK8VmdSbeUglXi91Y2vhsfhqJ8z9kaQXvj3/3qxlBm7ZMRBcSOhX3y5l7HJiYIOlVa856uxs2+Qm83Q3avPOjpZsqUxzB1wt6+JmRT8ZAc2goyLgtr8vNdAGFreZ1T3uXUs9RmIEAQYuilM31pwSdFlHOz2L4mUtjKg7lc8smpfOgdtaSp58NCI/FKlLCf7aXjz5r5+6GbyUz358wiUOOqeBxbmnJmNIKKb/JuaxeiPXAT+whNq3Mr0DGr1odDfprpIyFikV0c7nd7Z0G1HmAcRrentwaiMCOMMMFQ5B6e3rzoLmRjNb93w== diegocaspi@MBP-di-Diego.Home"
    ];
  };

  security.sudo.wheelNeedsPassword = false;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  networking.firewall.enable = true;

  zramSwap.enable = true;

  environment.systemPackages = with pkgs; [
    btop
    curl
    gptfdisk
    htop
    jq
    neovim
    nvme-cli
    parted
    pciutils
    ripgrep
    tmux
    usbutils
    vim
    wget
  ];
}
