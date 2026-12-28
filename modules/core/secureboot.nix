{ delib, ... }:
delib.module {
  name = "core.secureboot";

  nixos.always = { ... }: { pkgs, lib, ... }: {
    boot = {
      # Disable systemd-boot as it's replaced by Lanzaboote
      loader.systemd-boot.enable = lib.mkForce false;

      # Limine staged alongside Lanzaboote: signs its EFI with the same
      # Secure Boot keys (migrated from /etc/secureboot to /var/lib/sbctl via
      # `sbctl setup --migrate`). enrollConfig binds limine.conf's hash into
      # the signed binary; measured boot (PCR 8/9) is automatic under SB.
      loader.limine = {
        enable = true;
        efiSupport = true;
        maxGenerations = 3;
        enableEditor = false;
        enrollConfig = true;
        secureBoot.enable = true;
      };

      # systemd in initrd is the only initrd implementation since the
      # scripted one was removed, and it is enabled by default.

      # Lanzaboote Configuration
      lanzaboote = {
        enable = true;
        pkiBundle = "/etc/secureboot";
        measuredBoot = {
          enable = true;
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
