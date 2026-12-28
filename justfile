# Homelab NixOS operations for Turing Pi 2 (Turing RK1)

node1_host := "diegocaspi@192.168.2.144"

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
