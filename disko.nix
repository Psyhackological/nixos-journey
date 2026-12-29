{
  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/disk/by-id/nvme-eui.002538b631b54086";

    content = {
      type = "gpt";

      # Disko only accepts 100% as a percentage for GPT partitions.
      # Calculate 90% of the whole disk in MiB for sgdisk.
      preCreateHook = ''
        diskBytes=$(blockdev --getsize64 "$device")
        rootSize="$((diskBytes * 90 / 100 / 1024 / 1024))M"
      '';

      partitions = {
        ESP = {
          priority = 100;
          size = "2G";
          type = "EF00";

          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };

        root = {
          priority = 200;
          end = "+$rootSize";
          type = "8309"; # Linux LUKS

          content = {
            type = "luks";
            name = "cryptroot";
            extraFormatArgs = [
              "--type"
              "luks2"
            ];

            content = {
              type = "btrfs";

              subvolumes = {
                "/@" = {
                  mountpoint = "/";
                  mountOptions = [ "compress=zstd" ];
                };

                "/@home" = {
                  mountpoint = "/home";
                  mountOptions = [ "compress=zstd" ];
                };

                "/@nix" = {
                  mountpoint = "/nix";
                  mountOptions = [
                    "compress=zstd"
                    "noatime"
                  ];
                };

                "/@log" = {
                  mountpoint = "/var/log";
                  mountOptions = [ "compress=zstd" ];
                };
              };
            };
          };
        };
      };
    };
  };
}
