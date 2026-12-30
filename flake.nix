{
  description = "Homelab NixOS configurations for Turing Pi 2 (Turing RK1)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    tangled.url = "git+https://tangled.org/did:plc:j5hmlfdrwkvtxm7cjmu7j2is";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      sops-nix,
      rex,
      tangled,
      ...
    }:
    {
      nixosConfigurations = {
        nova-1 = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = { inherit self nixpkgs-unstable tangled; };
          modules = [
            sops-nix.nixosModules.sops
            rex.nixosModules.default
            tangled.nixosModules.knot-rs
            ./modules/common
            ./modules/hardware/turing-rk1.nix
            ./hosts/nova-1
          ];
        };
      };
    };
}
