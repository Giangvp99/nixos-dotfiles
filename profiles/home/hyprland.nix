{
  imports = [
    ../../modules/home/desktop/hyprland
    ../../modules/home/desktop/quickshell.nix
  ];

  my.desktop = {
    hyprland.enable = true;

    quickshell.enable = true;
  };
}
