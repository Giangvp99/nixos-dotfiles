{ inputs, repoPaths, ... }:
{
  imports = [
    inputs.nixvim.homeModules.nixvim
    ../../modules/home/programs/git.nix
    ../../modules/home/programs/gpg.nix
    ../../modules/home/programs/nixvim
    ../../modules/home/programs/codex.nix
  ];

  my.programs.git.enable = true;
  my.programs.gpg.enable = true;
  my.programs.nixvim.enable = true;
  my.programs.codex.enable = true;
  my.programs.git.extraSafeDirectories = [ repoPaths.repository ];
}
