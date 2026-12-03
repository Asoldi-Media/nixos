# Encrypted disk layout for NEW installs (owner decisions 2026-12-02/03: J-44 "encrypt new installs",
# J-84 "TPM unlock + recovery key in vault"). Same partitions as modules/hosts/disko.nix, but the
# root partition is LUKS2. It unlocks by itself at boot through the machine's own TPM2 chip
# (PCR 7, the Secure Boot state), so a remote reboot or power cut needs nobody at the keyboard.
# If the TPM refuses (firmware update, board swap, disk moved to another machine), the boot asks for
# the recovery key, which lives only in the private key vault (never in this public repo).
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
                # Only read while formatting in the installer. The install steps put the
                # vault's recovery key here and delete it again; nothing is stored in the repo.
                passwordFile = "/tmp/disk.key";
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

      # The systemd initrd (the only initrd in this NixOS release) reads the TPM2 at boot.
      security.tpm2.enable = true;
      boot.initrd.availableKernelModules = [ "tpm_crb" "tpm_tis" ];
    };
}
