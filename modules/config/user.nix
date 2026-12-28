{ delib, ... }:
delib.module {
  name = "user";

  # If you're not using NixOS, you can remove this entire block.
  nixos.always =
    { myconfig, ... }:
    {
      config,
      ...
    }:
    let
      inherit (myconfig.constants) username;
    in
    {
      # Passwords live in sops so they survive the ephemeral root.
      # Generate with: openssl passwd -6 (add via `sops secrets/secrets.yaml`)
      users.mutableUsers = false;

      sops.secrets."passwords/nithin".neededForUsers = true;
      sops.secrets."passwords/guest".neededForUsers = true;

      users = {
        groups.${username} = { };

        users.${username} = {
          isNormalUser = true;
          hashedPasswordFile = config.sops.secrets."passwords/nithin".path;
          # No `networkmanager` group: it grants a blanket passwordless
          # polkit yes over NetworkManager (including reading stored Wi-Fi
          # secrets). Daily active-session actions stay allowed by NM's own
          # policy defaults; changing system connections asks for the admin
          # password through polkit.
          extraGroups = [ "wheel" ];
        };

        # Second account. Its desktop lives in a rootless distrobox
        # container (modules/desktop/guest-desktop), so nothing graphical is
        # installed for it on the host. This block is only the account itself:
        # the name and the sops-sourced password. The groups the guest needs
        # live with the module that owns what this account may do, because
        # listing a group in both places concatenates the two lists.
        #
        # Same reasoning as nithin above: no `networkmanager` group.
        users.guest = {
          isNormalUser = true;
          hashedPasswordFile = config.sops.secrets."passwords/guest".path;
        };
      };
    };
}
