{
  description = "Homelab NixOS configurations for Turing Pi 2 (Turing RK1)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
  };

  outputs =
    { self, nixpkgs, ... }:
    {
      nixosConfigurations = {
        nova-1 = nixpkgs.lib.nixosSystem {
          system = "aarch64-linux";
          specialArgs = { inherit self; };
          modules = [
            ./modules/common
            ./modules/hardware/turing-rk1.nix
            ./hosts/nova-1
          ];
        };
      };
    };
}
