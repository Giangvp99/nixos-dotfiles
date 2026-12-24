{
  imports = [
    ../../modules/nixos/desktop/input.nix
    ../../modules/nixos/desktop/plasma.nix
    ../../modules/nixos/services/automount.nix
  ];

  my.desktop.input.enable = true;
  my.desktop.plasma.enable = true;
  my.services.automount.enable = true;
}
