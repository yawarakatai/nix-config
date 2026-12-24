_:

{
  disko.devices = {
    disk.main = {
      type = "disk";
      device = "/dev/disk/by-id/nvme-BC711_NVMe_SK_hynix_256GB____CDA3N81581070463W";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            priority = 1;
            name = "ESP";
            start = "1M";
            end = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [
                "fmask=0077"
                "dmask=0077"
              ];
            };
          };
          # Holds the store and the state that modules/storage/ephemeral-root.nix preserves.
          nix = {
            size = "100%";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/nix";
              mountOptions = [ "noatime" ];
            };
          };
        };
      };
    };

    # Everything outside /nix, homes included, is lost at every reboot.
    nodev."/" = {
      fsType = "tmpfs";
      mountOptions = [
        "mode=755"
        # Caps runaway writes; a tmpfs only uses the memory its files take.
        "size=2G"
      ];
    };
  };
}
