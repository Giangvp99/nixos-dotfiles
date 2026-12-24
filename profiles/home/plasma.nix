{ inputs, ... }:
{
  imports = [
    inputs.plasma-manager.homeModules.plasma-manager
    ../../modules/home/desktop/plasma.nix
    ../../modules/home/desktop/stylix-targets.nix
  ];

  my.desktop = {
    plasma.enable = true;
    stylixTargets.enable = true;
  };
}
