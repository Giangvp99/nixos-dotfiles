{
  imports = [
    ../../modules/home/programs/brave.nix
  ];

  my.programs.brave.enable = true;
  my.programs.brave.defaultBrowser = true;
}
