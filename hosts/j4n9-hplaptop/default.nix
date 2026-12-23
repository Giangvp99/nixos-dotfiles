{
  imports = [
    ./hardware.nix
    ../../profiles/nixos/base.nix
    ../../profiles/nixos/desktop.nix
    ../../profiles/nixos/hyprland.nix
    ../../profiles/nixos/maintenance.nix
    ../../profiles/nixos/backup.nix
    ../../profiles/nixos/laptop.nix
    ../../profiles/nixos/plasma.nix
    ../../profiles/nixos/docker.nix
    ../../profiles/nixos/flatpak.nix
    ../../profiles/nixos/secrets.nix
    ../../profiles/nixos/brave-policy.nix
  ];

  my.core.nix.trustedUsers = [ "root" "ntgiang" ];
  my.services.maintenance.checkUser = "ntgiang";
  home-manager.users.ntgiang.imports = [ ./home.nix ];

  networking.hostName = "j4n9-hplaptop";

  system.stateVersion = "26.05";
}
