{ config, lib, pkgs, ... }:
{
  imports = [
    ./hardware.nix
    ./dbus.nix
    ./greeter.nix
    ../../profiles/nixos/base.nix
    ../../profiles/nixos/desktop.nix
    ../../profiles/nixos/hyprland.nix
    ../../profiles/nixos/maintenance.nix
    ../../profiles/nixos/backup.nix
    ../../profiles/nixos/vm-guest.nix
  ];

  my.core.nix.trustedUsers = [ "root" "jj" ];
  my.services.maintenance.checkUser = "jj";
  home-manager.users.jj.imports = [ ./home.nix ];

  networking.hostName = "j4n9-boxes";
  networking.networkmanager.settings.main.systemd-resolved = config.services.resolved.enable;
  system.stateVersion = "26.05";

  services.qemuGuest.enable = true;

  # Wait for the user's compositor instead of attaching to the SDDM seat.
  systemd.services.spice-vdagentd.wantedBy = lib.mkForce [ ];
  systemd.paths.spice-vdagentd = {
    wantedBy = [ "graphical.target" ];
    pathConfig.PathExistsGlob = "/run/user/1000/wayland-[0-9]*";
  };

  # This native service can use RTKit directly. Keep the upstream modules
  # and change only the realtime module's portal preference.
  services.pipewire.wireplumber.configPackages = [
    (pkgs.runCommand "wireplumber-native-rtkit" { } ''
      mkdir -p "$out/share/wireplumber"
      substitute ${config.services.pipewire.wireplumber.package}/share/wireplumber/wireplumber.conf \
        "$out/share/wireplumber/wireplumber.conf" \
        --replace-fail "nice.level   = -11" "nice.level = -11
          rtportal.enabled = false"
    '')
  ];

  # Restrict the EFI partition and systemd-boot random seed to root.
  fileSystems."/boot".options = lib.mkForce [ "fmask=0177" "dmask=0077" ];

  services.pipewire.wireplumber.extraConfig."51-no-bluetooth" =
    lib.mkIf (!config.hardware.bluetooth.enable) {
      "wireplumber.profiles".main = {
        "monitor.bluez" = "disabled";
        "monitor.bluez-midi" = "disabled";
      };
    };

  hardware.graphics.enable = true;

  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
    };
    defaultSession = "hyprland-uwsm";
  };

  my.services.backup = {
    packagesOnly = false;
    restic = {
      repository = "/var/backups/restic/nixos";
      passwordFile = "/var/lib/nixos-backup/password";
      paths = [ config.my.paths.repository ];
    };
  };

}
