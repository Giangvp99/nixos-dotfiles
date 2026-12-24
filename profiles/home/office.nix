{
  imports = [
    ../../modules/home/programs/onlyoffice.nix
    ../../modules/home/programs/keepass.nix
  ];

  my.programs.onlyoffice.enable = true;
  my.programs.keepass.enable = true;
}
