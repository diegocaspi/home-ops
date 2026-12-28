# home-ops

Declarative NixOS configurations for the Turing Pi 2 homelab (Turing RK1 / Rockchip RK3588 nodes).

> The previous Talos + Flux Kubernetes cluster (`nova`) is archived at git tag `archive/nova-k8s`.

## Hardware Topology

| Slot | Hostname | IP | Hardware | RAM | Storage | Status |
| --- | --- | --- | --- | --- | --- | --- |
| Node 1 | `nova-1` | `192.168.2.144` | Turing RK1 (RK3588, `aarch64`) | 16 GB | 31 GB eMMC (U-Boot) + 500 GB NVMe (NixOS) | Active |
| Node 2 | — | — | Turing RK1 (RK3588, `aarch64`) | 32 GB | 31 GB eMMC + 500 GB NVMe | Idle (powered off) |

## Repository Structure

- `flake.nix`: Flake entrypoint (`nixosConfigurations.nova-1`, `nixos-26.11`).
- `modules/hardware/turing-rk1.nix`: Shared Turing RK1 (RK3588) hardware, mainline kernel, DTB, serial console, and U-Boot EFI settings.
- `modules/common/`: Base NixOS configuration (Nix settings, SSH, user, firewall, CLI packages).
- `hosts/nova-1/`: Host-specific configuration and NVMe filesystem layout for Node 1.
- `scripts/install-nvme.sh`: One-time NVMe partitioning and `nixos-install` bootstrap helper run from Armbian on Node 1.

## Day-2 Workflow

- From Node 1 directly:
  ```bash
  git pull && sudo nixos-rebuild switch --flake .#nova-1
  ```
- Remotely from macOS (with Nix installed):
  ```bash
  just rebuild-nova-1
  ```
