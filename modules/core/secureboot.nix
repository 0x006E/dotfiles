{ delib, ... }:
delib.module {
  name = "core.secureboot";

  nixos.always = { ... }: { pkgs, lib, ... }: {
    boot = {
      # Disable systemd-boot as it's replaced by Lanzaboote
      loader.systemd-boot.enable = lib.mkForce false;

      # Limine is enabled in a separate generation after sbctl keys are
      # preseeded into /persist/var/lib/sbctl. Enabling both Lanzaboote and
      # Limine with Secure Boot conflicts on systemd.services.fwupd-efi.

      # systemd in initrd is the only initrd implementation since the
      # scripted one was removed, and it is enabled by default.

      # Lanzaboote Configuration
      lanzaboote = {
        enable = true;
        pkiBundle = "/etc/secureboot";
        measuredBoot = {
          enable = true;
          # systemd 262's pcrlock components do not recognize every PCR 4
          # event from the booted UKI; strict=yes makes activation fail
          # ("PCR 4 ... unrecognized measurements"). Keep 0 and 7 enforced
          # and allow PCR 4 to be dropped from the policy.
          strict = false;
          pcrs = [
            0
            4
            7
          ];
        };
        settings = {
          reboot-for-bitlocker = true; # Enable BitLocker compatibility
        };
      };
    };

    # Required Tools
    environment.systemPackages = [
      pkgs.sbctl # Secure Boot key management and signing utility
    ];
  };
}
