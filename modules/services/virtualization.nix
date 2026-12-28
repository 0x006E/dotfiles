{
  delib,
  lib,
  pkgs,
  ...
}:
delib.module {
  name = "services.virtualization";
  options = delib.singleEnableOption true;

  nixos.ifEnabled =
    { myconfig, ... }:
    let
      inherit (myconfig.constants) username;
    in
    {
      virtualisation = {
        libvirtd.enable = true;
        spiceUSBRedirection.enable = true;
        waydroid.enable = true;

        # Rootless docker: the daemon runs as the login user instead of root,
        # so docker-group membership is no longer root-equivalent. /persist
        # is btrfs, which cannot back overlay2 as upperdir; use fuse-overlayfs
        # like the podman storage config in desktop.guest-desktop.
        docker.rootless = {
          enable = true;
          setSocketVariable = true;
          daemon.settings = {
            "storage-driver" = "fuse-overlayfs";
          };
        };
      };

      programs.virt-manager.enable = true;

      services = {
        qemuGuest.enable = true;
        spice-webdavd.enable = true;
      };

      networking = {
        nftables.enable = true;
        firewall.trustedInterfaces = [
          "virbr0"
          "br0"
        ];
      };

      # Only launch the rootless daemon for the owner. The guest already has
      # rootless podman for its distrobox desktop and does not need docker.
      systemd.user.services.docker.unitConfig.ConditionUser = lib.mkForce username;

      # Rootless docker maps the /etc/subuid range through newuidmap and
      # newgidmap, which exist only as setuid helpers when shadow is enabled.
      security.shadow.enable = true;

      # Deliberately no extraGroups here: "docker" is root-equivalent and
      # "libvirtd" bypasses polkit. System libvirt management now asks for
      # admin authentication (wheel), and qemu:///session works per-user.

      environment.systemPackages = with pkgs; [
        virtiofsd
      ];
    };
}
