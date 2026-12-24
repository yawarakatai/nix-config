{
  # Reinstalling the router must leave the backup disk intact.
  fileSystems."/srv/backup" = {
    device = "/dev/disk/by-id/nvme-WD_BLACK_SN770_1TB_22134E800783-part1";
    fsType = "ext4";
    options = [
      "noatime"
      "nodev"
      "nosuid"
      "noexec"
      # A failed backup disk must not keep the router from booting.
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };
}
