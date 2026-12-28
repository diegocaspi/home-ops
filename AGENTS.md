# Repository Guidelines

## Project Structure

This repository manages NixOS configurations for a Turing Pi 2 homelab running Turing RK1 (Rockchip RK3588, `aarch64-linux`) modules.

- `flake.nix`: Flake inputs (`nixpkgs` on `nixos-26.11`) and `nixosConfigurations`.
- `modules/hardware/turing-rk1.nix`: Hardware support for Turing RK1 (mainline kernel, `rk3588-turing-rk1.dtb`, `ttyS9` UART console, U-Boot EFI with `canTouchEfiVariables = false`).
- `modules/common/`: Shared base NixOS modules (users, SSH, Nix GC/optimise, firewall, CLI tools).
- `hosts/<hostname>/`: Per-host networking, stateVersion, and filesystem configuration.
- `scripts/`: Bootstrap and operational shell scripts (`set -euo pipefail`).

The previous Talos/Flux Kubernetes cluster is archived at tag `archive/nova-k8s`.

## Conventions

- Keep Turing RK1 hardware configuration in `modules/hardware/turing-rk1.nix` so additional nodes (e.g., Node 2) can reuse it cleanly.
- Never overwrite sectors `0..32767` (first 16 MiB) of `/dev/mmcblk0` on Turing RK1 nodes unless intentionally flashing U-Boot (`u-boot-rockchip.bin` at 32 KiB offset).
- Do not commit plaintext secrets; use `sops-nix` / `.sops.yaml` for encrypted secrets.
- Use Conventional Commit prefixes (`feat:`, `fix:`, `chore:`).
