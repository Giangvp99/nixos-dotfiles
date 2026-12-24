{
  imports = [
    ../../modules/nixos/desktop/audio.nix
    ../../modules/nixos/desktop/stylix.nix
  ];

  my.desktop.audio.enable = true;
  my.desktop.stylix.enable = true;
  my.desktop.stylix.theme = "gruvbox-dark-medium";
}
