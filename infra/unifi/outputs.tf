output "local_dns_records" {
  description = "Local DNS records managed on UniFi"
  value = {
    nova1  = "${unifi_dns_record.nova1.name} -> ${unifi_dns_record.nova1.value}"
    immich = "${unifi_dns_record.immich.name} -> ${unifi_dns_record.immich.value}"
  }
}

output "firewall_policies" {
  description = "Zone-based firewall policies managed on UniFi"
  value = {
    allow_home_to_immich = unifi_firewall_policy.allow_home_to_immich.id
  }
}
