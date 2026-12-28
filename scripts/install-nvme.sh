#!/usr/bin/env bash
set -euo pipefail

# Run this script as root on Turing RK1 Node 1 (after booting Armbian from eMMC)
# to partition /dev/nvme0n1 and install NixOS from this flake.

NVME_DEV="${NVME_DEV:-/dev/nvme0n1}"
HOST="${HOST:-nova-1}"
REPO_DIR="${REPO_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"

if [[ "$(id -u)" -ne 0 ]]; then
  echo "Error: run as root (sudo $0)" >&2
  exit 1
fi

if [[ ! -b "$NVME_DEV" ]]; then
  echo "Error: block device $NVME_DEV not found" >&2
  exit 1
fi

if [[ ! -f "$REPO_DIR/flake.nix" ]]; then
  echo "Error: flake.nix not found in $REPO_DIR" >&2
  exit 1
fi

echo "=== Target disk: $NVME_DEV ==="
lsblk "$NVME_DEV"
echo ""
read -r -p "This will WIPE $NVME_DEV and install NixOS ($HOST). Type YES to continue: " confirm
if [[ "$confirm" != "YES" ]]; then
  echo "Aborted."
  exit 1
fi

echo "=== Installing required host partitioning tools (if missing) ==="
if ! command -v sgdisk >/dev/null 2>&1 || ! command -v mkfs.vfat >/dev/null 2>&1 || ! command -v git >/dev/null 2>&1; then
  apt-get update
  apt-get install -y gdisk dosfstools e2fsprogs curl xz-utils git
fi

echo "=== Partitioning $NVME_DEV (GPT: 1GiB ESP + remainder ext4 nixos) ==="
umount -R /mnt 2>/dev/null || true
wipefs -a "$NVME_DEV"
sgdisk --zap-all "$NVME_DEV"
sgdisk -n 1:2048:+1G -t 1:EF00 -c 1:ESP "$NVME_DEV"
sgdisk -n 2:0:0 -t 2:8300 -c 2:nixos "$NVME_DEV"
partprobe "$NVME_DEV"
udevadm settle

mkfs.vfat -F 32 -n ESP "${NVME_DEV}p1"
mkfs.ext4 -F -L nixos "${NVME_DEV}p2"

echo "=== Mounting target filesystems ==="
mkdir -p /mnt
mount /dev/disk/by-label/nixos /mnt
mkdir -p /mnt/boot
mount /dev/disk/by-label/ESP /mnt/boot

echo "=== Ensuring Nix is installed ==="
if ! command -v nix >/dev/null 2>&1; then
  curl -L https://nixos.org/nix/install | sh -s -- --daemon --yes
fi

if [[ -f /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
  # shellcheck disable=SC1091
  source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

echo "=== Running nixos-install for flake $REPO_DIR#$HOST ==="
export NIX_CONFIG="experimental-features = nix-command flakes"
nix shell github:NixOS/nixpkgs/nixos-26.11#nixos-install-tools -c \
  nixos-install --flake "$REPO_DIR#$HOST" --root /mnt --no-root-passwd

echo ""
echo "=== NixOS installation to $NVME_DEV complete! ==="
echo ""
echo "Next step: hand off boot from eMMC (mmcblk0) to NVMe (nvme0n1)"
echo "WITHOUT touching U-Boot in the first 16 MiB of /dev/mmcblk0:"
echo ""
echo "  1. Reversible test (rename Armbian boot files on eMMC so U-Boot falls through to NVMe EFI):"
echo "       mv /boot/boot.scr /boot/boot.scr.bak 2>/dev/null || true"
echo "       mv /boot/extlinux /boot/extlinux.bak 2>/dev/null || true"
echo "       mv /boot/efi /boot/efi.bak 2>/dev/null || true"
echo "       sync && reboot"
echo ""
echo "  2. Watch serial console from your Mac:"
echo "       tpi uart -n 1 get"
echo ""
echo "  3. Once booted into NixOS (ssh diegocaspi@192.168.2.144), confirm:"
echo "       findmnt / /boot"
echo "     You can then safely delete Armbian data partitions on /dev/mmcblk0"
echo "     (NEVER overwrite sectors 0..32767 / first 16 MiB where U-Boot lives)."
