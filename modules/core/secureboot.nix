{ delib, ... }:
delib.module {
  name = "core.secureboot";

  nixos.always = { ... }: { pkgs, lib, ... }: {
    boot = {
      # systemd-boot is replaced by Limine.
      loader.systemd-boot.enable = lib.mkForce false;

      # Limine signs its EFI with the same enrolled Secure Boot keys via
      # sbctl (/var/lib/sbctl, persisted on /persist). enrollConfig binds
      # limine.conf's hash into the signed binary; measured boot (PCR 8/9)
      # is automatic under Secure Boot with an enrolled config hash.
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

      # Lanzaboote disabled: both loaders defining systemd.services.fwupd-efi
      # conflicts under Secure Boot. Keep pkiBundle for the persisted key
      # directory entry in modules/core/impermanence.nix.
      lanzaboote = {
        enable = false;
        pkiBundle = "/etc/secureboot";
      };
    };

    # Required Tools
    environment.systemPackages = [
      pkgs.sbctl # Secure Boot key management and signing utility
    ];

    # nixpkgs builds sbctl with DatabasePath=/etc/secureboot, so the old
    # Lanzaboote key bundle still there makes sbctl abort with "old
    # configuration detected" unless an explicit config file exists.
    # Point it at the migrated /var/lib/sbctl keys used by Limine.
    environment.etc."sbctl/sbctl.conf".source = pkgs.writeText "sbctl.conf" ''
      landlock: true
      keydir: /var/lib/sbctl/keys
      guid: /var/lib/sbctl/GUID
      files_db: /var/lib/sbctl/files.json
      bundles_db: /var/lib/sbctl/bundles.json
    '';
  };
}
