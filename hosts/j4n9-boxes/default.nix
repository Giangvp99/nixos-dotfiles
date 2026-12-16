{ config, lib, ... }:
{
  imports = [
    ./hardware.nix
    ../../profiles/nixos/common.nix
    ../../profiles/nixos/hyprland.nix
  ];
  networking.hostName = "j4n9-boxes";
  system.stateVersion = "26.05";

  services.spice-vdagentd.enable = true;
  services.qemuGuest.enable = true;

  hardware.graphics.enable = true;

  my.security.secrets.enable = lib.mkForce false;

  my.services.backup = {
    packagesOnly = lib.mkForce false;
    restic = {
      repository = "/var/backups/restic/nixos";
      passwordFile = "/var/lib/nixos-backup/password";
      paths = [ config.my.paths.repository ];
    };
  };

  networking.networkmanager.enable = lib.mkForce true;
}
