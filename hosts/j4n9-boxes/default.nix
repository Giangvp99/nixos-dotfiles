{ config, ... }:
{
  imports = [
    ./hardware.nix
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
  system.stateVersion = "26.05";

  services.qemuGuest.enable = true;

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
