{
  imports = [
    ../../modules/home/core/xdg.nix
    ../../modules/home/programs/archive.nix
    ../../modules/home/programs/yazi.nix
    ../../modules/home/shell/alacritty.nix
    ../../modules/home/shell/zsh.nix
    ../../modules/home/shell/zoxide.nix
  ];

  my.core.xdg.enable = true;
  my.programs.archive.enable = true;
  my.programs.yazi.enable = true;
  my.shell.alacritty.enable = true;
  my.shell.zsh.enable = true;
  my.shell.zoxide.enable = true;
  programs.home-manager.enable = true;
}
