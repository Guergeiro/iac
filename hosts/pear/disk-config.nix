{
  flake.nixosModules."pear-disk-config" = {
    fileSystems."/nix".neededForBoot = true;
    fileSystems."/persistent".neededForBoot = true; # sometimes needed too
    fileSystems."/home".neededForBoot = true;

    disko.devices.nodev = {
      "/" = {
        fsType = "tmpfs";
        mountOptions = [
          "size=25%"
          "mode=755"
        ];
      };
    };

    disko.devices.disk.main = {
      device = "/dev/disk/by-id/ata-SAMSUNG_MZHPU256HCGL-00004_S1NCNYAF601044";
      type = "disk";

      content.type = "gpt";

      content.partitions.boot = {
        name = "boot";
        size = "1M";
        type = "EF02";
      };

      content.partitions.esp = {
        name = "ESP";
        size = "1G";
        type = "EF00";

        content = {
          type = "filesystem";
          format = "vfat";
          mountpoint = "/boot";
        };
      };

      content.partitions.swap = {
        size = "16G";

        content = {
          type = "swap";
          resumeDevice = true;
        };
      };

      content.partitions.root = {
        name = "root";
        size = "100%";

        content = {
          type = "btrfs";
          extraArgs = [ "-f" ];

          subvolumes = {
            "/persistent" = {
              mountOptions = [
                "subvol=persistent"
                "noatime"
              ];
              mountpoint = "/persistent";
            };

            "/nix" = {
              mountOptions = [
                "subvol=nix"
                "noatime"
              ];
              mountpoint = "/nix";
            };
          };
        };
      };
    };

    disko.devices.disk.hdd = {
      device = "/dev/disk/by-id/ata-ST1500LM006_HN-M151RAD_S35LJ9CG200068";
      type = "disk";

      content.type = "gpt";

      content.partitions.root = {
        name = "root";
        size = "100%";

        content = {
          type = "btrfs";
          extraArgs = [ "-f" ];

          subvolumes = {
            "/home" = {
              mountOptions = [
                "subvol=home"
                "noatime"
              ];
              mountpoint = "/home";
            };
          };
        };
      };
    };
  };
}
