{
  delib,
  lib,
  pkgs,
  pkgs-small,
  ...
}:
delib.module {
  name = "services.printing";
  options = delib.singleEnableOption true;

  nixos.ifEnabled =
    { myconfig, ... }:
    let
      inherit (myconfig.constants) username;
    in
    {
      services.printing.enable = true;
      services.avahi = {
        enable = true;
        nssmdns4 = true;
        openFirewall = true;
      };

      hardware = {
        sane.enable = true;
        sane.extraBackends = [ pkgs-small.hplipWithPlugin ];
      };

      services = {
        printing.drivers = [
          pkgs-small.hplipWithPlugin
        ];
      };

      users.users.${username}.extraGroups = [
        "scanner"
        "lp"
      ];

      # NixOS's printing module adds a rule auto-approving cups-pk-helper's
      # all-edit action for the wheel group without a password. Rules are
      # evaluated in order until one returns a result, so prepend a rule that
      # requires the usual wheel-admin authentication instead. Printing itself
      # is unaffected; only changing system printer configuration asks for it.
      security.polkit.extraConfig = lib.mkBefore ''
        polkit.addRule(function(action, subject) {
          if (action.id == "org.opensuse.cupspkhelper.mechanism.all-edit") {
            return polkit.Result.AUTH_ADMIN_KEEP;
          }
        });
      '';

      environment.systemPackages = with pkgs; [
        simple-scan
      ];
    };
}
