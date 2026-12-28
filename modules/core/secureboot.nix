{ delib, ... }:
delib.module {
  name = "core.secureboot";

  nixos.always =
    { ... }:
    {
      pkgs,
      lib,
      config,
      ...
    }:
    let
      colors = config.lib.stylix.colors;
    in
    {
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

          # Chainload Windows Boot Manager from the ESP. Under Secure Boot with
          # an enrolled config hash, efi-chainloaded images are verified by the
          # firmware so no blake2b hash suffix is required here.
          extraEntries = ''
            /Windows 10
                protocol: efi_chainload
                path: boot():/EFI/Microsoft/Boot/bootmgfw.efi
          '';

          # Stylix already sets wallpaper, wallpaperStyle, backdrop, foreground
          # and palettes from the active rice. Add the branding accents and a
          # semi-transparent terminal over the wallpaper.
          style = {
            interface = {
              branding = "ntsv";
              brandingColor = colors.base0D;
              helpColor = colors.base0B;
              helpColorBright = colors.base05;
            };
            graphicalTerminal = {
              # 0x20 = ~12% opaque so the wallpaper shows through clearly.
              background = lib.mkForce "20${colors.base00}";
              margin = 96;
              marginGradient = 0;
            };
          };
        };

        # systemd in initrd is the only initrd implementation since the
        # scripted one was removed, and it is enabled by default.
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
