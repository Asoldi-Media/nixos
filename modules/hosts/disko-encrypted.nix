# Encrypted disk layout for NEW installs (Dec 2026). Same partitions as modules/hosts/disko.nix, but the
# root partition is LUKS2. It unlocks by itself at boot through the machine's own TPM2 chip, so a remote
# reboot or power cut needs nobody at the keyboard. If the TPM refuses (TPM reset, board swap, disk moved
# to another machine), the boot asks for the recovery key, which is kept in the owner's private key vault
# (never in this public repo). What this protects: a disk that leaves the machine (theft of the disk,
# repair, disposal). It does NOT protect a stolen whole machine while Secure Boot is off; see README.
# Existing machines keep modules/hosts/disko.nix and are not touched.
{ inputs, ... }:
{
  flake.nixosModules.diskoEncrypted =
    { lib, ... }:
    {
      imports = [ inputs.disko.nixosModules.disko ];

      disko.devices.disk.main = {
        type = "disk";
        device = lib.mkDefault "/dev/nvme0n1";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              size = "1G";
              type = "EF00";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              size = "100%";
              content = {
                type = "luks";
                name = "cryptroot";
                # Read by disko in the installer only (format, and mount for repairs). The install steps
                # put the recovery key here WITHOUT a trailing newline and shred it afterwards.
                passwordFile = "/tmp/disk.key";
                extraFormatArgs = [ "--type" "luks2" ];
                settings = {
                  allowDiscards = true;
                  crypttabExtraOpts = [ "tpm2-device=auto" ];
                };
                content = {
                  type = "filesystem";
                  format = "ext4";
                  mountpoint = "/";
                };
              };
            };
          };
        };
      };

      # TPM2 unlock in the systemd initrd (default on; explicit so it is not lost silently).
      boot.initrd.systemd.tpm2.enable = true;

      # TPM-only unlock: without this, anyone at the boot menu could add init=/bin/sh and get root
      # on the already unlocked disk.
      boot.loader.systemd-boot.editor = false;
    };
}
