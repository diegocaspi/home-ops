output "nfs_exports" {
  description = "NFSv4 export paths on TrueNAS for NixOS mounts"
  value = {
    tangled_lfs    = truenas_nfs_share.tangled_lfs.path
    tangled_backup = truenas_nfs_share.tangled_backup.path
    immich_library = truenas_nfs_share.immich_library.path
  }
}
