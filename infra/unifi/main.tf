locals {
  nova1_ip = "192.168.2.144"
}

data "unifi_firewall_zone" "internal" {
  name = "Internal"
}

data "unifi_network" "home" {
  name = "Default"
}

# ── Local DNS Records ─────────────────────────────────────────────────────────

resource "unifi_dns_record" "nova1" {
  name        = "nova-1.internal"
  record_type = "A"
  value       = local.nova1_ip
  ttl         = "5m"
}

resource "unifi_dns_record" "immich" {
  name        = "immich.internal"
  record_type = "A"
  value       = local.nova1_ip
  ttl         = "5m"
}

# ── Zone-Based Firewall Policies ──────────────────────────────────────────────

# Allow clients on the `home` Wi-Fi network (Default / 192.168.1.0/24) to reach
# Immich on nova-1 (192.168.2.144:2283) despite Homelab VLAN isolation.
resource "unifi_firewall_policy" "allow_home_to_immich" {
  name                 = "Allow Home to Immich (nova-1)"
  description          = "Managed by home-ops OpenTofu: allow home Wi-Fi (192.168.1.0/24) to access Immich on nova-1:2283"
  action               = "ALLOW"
  protocol             = "tcp"
  logging              = false
  create_allow_respond = true

  source = {
    zone_id         = data.unifi_firewall_zone.internal.id
    matching_target = "NETWORK"
    network_ids     = [data.unifi_network.home.id]
  }

  destination = {
    zone_id            = data.unifi_firewall_zone.internal.id
    matching_target    = "IP"
    ips                = [local.nova1_ip]
    port               = 2283
    port_matching_type = "SPECIFIC"
  }
}
