{ pkgs
, ...
}:
{
  imports = [
    ./hardware.nix
    ../../profiles/nixos/base.nix
    ../../profiles/nixos/desktop.nix
    ../../profiles/nixos/hyprland.nix
    ../../profiles/nixos/maintenance.nix
    ../../profiles/nixos/backup.nix
    ../../profiles/nixos/vm-guest.nix
    ../../profiles/nixos/secrets.nix
    ../../profiles/nixos/brave-policy.nix
  ];

  my.core.nix.trustedUsers = [ "root" "jj" ];
  my.services.maintenance.checkUser = "jj";
  home-manager.users.jj.imports = [ ./home.nix ];

  networking.hostName = "j4n9-proxmox";

  system.stateVersion = "26.05";

  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd start-hyprland";
      user = "greeter";
    };
  };
}
