locals {
  pool           = "main"
  nova1_ip       = "192.168.2.144"
  managed_comment = "managed-by:home-ops"
}

resource "truenas_dataset" "homelab" {
  name        = "${local.pool}/homelab"
  compression = "lz4"
  atime       = "OFF"
  comments    = "Homelab NixOS service datasets (${local.managed_comment})"
}

# ── Tangled Knot ──────────────────────────────────────────────────────────────

resource "truenas_dataset" "tangled" {
  name        = "${truenas_dataset.homelab.name}/tangled"
  compression = "lz4"
  atime       = "OFF"
  comments    = "Tangled Knot storage (${local.managed_comment})"
}

resource "truenas_dataset" "tangled_lfs" {
  name        = "${truenas_dataset.tangled.name}/lfs"
  recordsize  = "1M"
  compression = "lz4"
  atime       = "OFF"
  comments    = "Tangled Knot Git LFS & ATProto attachments (${local.managed_comment})"
}

resource "truenas_dataset" "tangled_backup" {
  name        = "${truenas_dataset.tangled.name}/backup"
  recordsize  = "128K"
  compression = "zstd"
  atime       = "OFF"
  comments    = "Tangled Knot periodic backups from nova-1 NVMe (${local.managed_comment})"
}

resource "truenas_nfs_share" "tangled_lfs" {
  path          = truenas_dataset.tangled_lfs.mountpoint
  comment       = "nova-1 Tangled Knot LFS (${local.managed_comment})"
  enabled       = true
  hosts         = [local.nova1_ip]
  maproot_user  = "root"
  maproot_group = "root"
}

resource "truenas_nfs_share" "tangled_backup" {
  path          = truenas_dataset.tangled_backup.mountpoint
  comment       = "nova-1 Tangled Knot backups (${local.managed_comment})"
  enabled       = true
  hosts         = [local.nova1_ip]
  maproot_user  = "root"
  maproot_group = "root"
}

resource "truenas_periodic_snapshot_task" "tangled_daily" {
  dataset        = truenas_dataset.tangled.name
  recursive      = true
  lifetime_value = 30
  lifetime_unit  = "DAY"
  naming_schema  = "homelab-%Y-%m-%d_%H-%M"
  enabled        = true

  schedule = {
    minute = "0"
    hour   = "3"
    dom    = "*"
    month  = "*"
    dow    = "*"
  }
}

# ── Immich ────────────────────────────────────────────────────────────────────

resource "truenas_dataset" "immich_library" {
  name        = "${local.pool}/media/immich_library"
  recordsize  = "128K"
  compression = "lz4"
  atime       = "OFF"
  comments    = "Immich media library (${local.managed_comment})"

  lifecycle {
    prevent_destroy = true
  }
}

resource "truenas_snapshot" "immich_pre_migration" {
  dataset = truenas_dataset.immich_library.name
  name    = "pre-nixos-migration"
}

resource "truenas_nfs_share" "immich_library" {
  path          = truenas_dataset.immich_library.mountpoint
  comment       = "nova-1 Immich media library (${local.managed_comment})"
  enabled       = true
  hosts         = [local.nova1_ip]
  maproot_user  = "root"
  maproot_group = "root"
}

resource "truenas_periodic_snapshot_task" "immich_daily" {
  dataset        = truenas_dataset.immich_library.name
  recursive      = false
  lifetime_value = 30
  lifetime_unit  = "DAY"
  naming_schema  = "homelab-%Y-%m-%d_%H-%M"
  enabled        = true

  schedule = {
    minute = "30"
    hour   = "3"
    dom    = "*"
    month  = "*"
    dow    = "*"
  }
}
