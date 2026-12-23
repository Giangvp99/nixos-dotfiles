{
  imports = [
    ../../profiles/home/base.nix
    ../../profiles/home/development.nix
    ../../profiles/home/hyprland.nix
    ../../profiles/home/vietnamese-input.nix
    ../../profiles/home/browser.nix
  ];

  my.desktop.hyprland.lockOnlyOnIdle = true;
}
