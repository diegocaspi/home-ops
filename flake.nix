{
  description = "Homelab NixOS configurations for Turing Pi 2 (Turing RK1)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      sops-nix,
      ...
    }:
    {
      nixosConfigurations = {
        nova-1 = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = { inherit self; };
          modules = [
            sops-nix.nixosModules.sops
            ./modules/common
            ./modules/hardware/turing-rk1.nix
            ./hosts/nova-1
          ];
        };
      };
    };
}
