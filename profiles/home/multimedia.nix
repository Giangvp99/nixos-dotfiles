{
  imports = [
    ../../modules/home/programs/media.nix
    ../../modules/home/programs/shotcut.nix
  ];

  my.programs.media.enable = true;
  my.programs.shotcut.enable = true;
}
