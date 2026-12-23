{
  imports = [
    ../../modules/home/programs/telegram.nix
    ../../modules/home/programs/viber.nix
  ];

  my.programs.telegram.enable = true;
  my.programs.viber.enable = true;
}
