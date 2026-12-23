{
  imports = [
    ../../modules/nixos/services/flatpak.nix
  ];

  my.services.flatpak.enable = true;
}
