# Homelab NixOS operations for Turing Pi 2 (Turing RK1)

node1_host := "diegocaspi@nova-1"

# List available recipes
default:
    @just --list

# Check Turing Pi 2 node power status
power-status:
    tpi power status

# Power on a Turing Pi node (1-4)
power-on node:
    tpi power on -n {{ node }}

# Power off a Turing Pi node (1-4)
power-off node:
    tpi power off -n {{ node }}

# Reset a Turing Pi node (1-4)
power-reset node:
    tpi power reset -n {{ node }}

# Read UART serial buffer for a Turing Pi node (1-4)
uart node:
    tpi uart -n {{ node }} get

# Rebuild nova-1 remotely (evaluates locally if nix is installed, builds natively on nova-1)
rebuild-nova-1:
    nixos-rebuild switch --flake .#nova-1 --target-host {{ node1_host }} --build-host {{ node1_host }} --sudo

# SSH into nova-1
ssh-nova-1:
    ssh {{ node1_host }}

# Run OpenTofu against infra/truenas with R2 & TrueNAS secrets decrypted via SOPS
[private]
[positional-arguments]
_truenas-tofu *args:
    #!/usr/bin/env bash
    set -euo pipefail
    export SOPS_AGE_KEY_FILE="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
    R2_ACCOUNT_ID="$(sops -d --extract '["r2_account_id"]' secrets/tofu.sops.yaml)"
    export AWS_ACCESS_KEY_ID="$(sops -d --extract '["r2_access_key_id"]' secrets/tofu.sops.yaml)"
    export AWS_SECRET_ACCESS_KEY="$(sops -d --extract '["r2_secret_access_key"]' secrets/tofu.sops.yaml)"
    TRUENAS_HOST="$(sops -d --extract '["truenas_host"]' secrets/tofu.sops.yaml)"
    export TRUENAS_ENDPOINT="wss://${TRUENAS_HOST}/api/current"
    export TRUENAS_API_KEY="$(sops -d --extract '["truenas_api_key"]' secrets/tofu.sops.yaml)"
    cd infra/truenas
    if [[ "${1:-}" == "init" ]]; then
      shift
      exec tofu init -backend-config="endpoints={s3=\"https://${R2_ACCOUNT_ID}.r2.cloudflarestorage.com\"}" "$@"
    fi
    exec tofu "$@"

# Initialize OpenTofu for TrueNAS (Cloudflare R2 remote state)
truenas-init:
    @just _truenas-tofu init

# Plan TrueNAS ZFS datasets, NFS shares, and snapshot tasks
truenas-plan:
    @just _truenas-tofu plan

# Apply TrueNAS ZFS datasets, NFS shares, and snapshot tasks
truenas-apply:
    @just _truenas-tofu apply

# Run OpenTofu against infra/unifi with R2 & UniFi secrets decrypted via SOPS
[private]
[positional-arguments]
_unifi-tofu *args:
    #!/usr/bin/env bash
    set -euo pipefail
    export SOPS_AGE_KEY_FILE="${SOPS_AGE_KEY_FILE:-$HOME/.config/sops/age/keys.txt}"
    R2_ACCOUNT_ID="$(sops -d --extract '["r2_account_id"]' secrets/tofu.sops.yaml)"
    export AWS_ACCESS_KEY_ID="$(sops -d --extract '["r2_access_key_id"]' secrets/tofu.sops.yaml)"
    export AWS_SECRET_ACCESS_KEY="$(sops -d --extract '["r2_secret_access_key"]' secrets/tofu.sops.yaml)"
    export UNIFI_API="$(sops -d --extract '["unifi_api_url"]' secrets/tofu.sops.yaml)"
    export UNIFI_API_KEY="$(sops -d --extract '["unifi_api_key"]' secrets/tofu.sops.yaml)"
    cd infra/unifi
    if [[ "${1:-}" == "init" ]]; then
      shift
      exec tofu init -backend-config="endpoints={s3=\"https://${R2_ACCOUNT_ID}.r2.cloudflarestorage.com\"}" "$@"
    fi
    exec tofu "$@"

# Initialize OpenTofu for UniFi (Cloudflare R2 remote state)
unifi-init:
    @just _unifi-tofu init

# Plan UniFi firewall policies and local DNS records
unifi-plan:
    @just _unifi-tofu plan

# Apply UniFi firewall policies and local DNS records
unifi-apply:
    @just _unifi-tofu apply
