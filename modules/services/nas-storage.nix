{
  ...
}:

let
  nasIp = "192.168.2.250";
  nfsOptions = [
    "nfsvers=4.2"
    "noatime"
    "hard"
    "timeo=600"
    "retrans=3"
    "_netdev"
    "x-systemd.automount"
    "x-systemd.mount-timeout=30"
  ];
in
{
  boot.supportedFilesystems = [ "nfs" ];

  fileSystems."/mnt/nas/tangled/lfs" = {
    device = "${nasIp}:/mnt/main/homelab/tangled/lfs";
    fsType = "nfs";
    options = nfsOptions;
  };

  fileSystems."/mnt/nas/tangled/backup" = {
    device = "${nasIp}:/mnt/main/homelab/tangled/backup";
    fsType = "nfs";
    options = nfsOptions;
  };

  fileSystems."/mnt/nas/immich" = {
    device = "${nasIp}:/mnt/main/media/immich_library";
    fsType = "nfs";
    options = nfsOptions;
  };
}
