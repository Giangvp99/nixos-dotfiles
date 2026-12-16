{ config
, lib
, pkgsUnstable
, ...
}:

let
  cfg = config.my.programs.codex;
in
{
  options.my.programs.codex = {
    enable = lib.mkEnableOption "OpenAI Codex CLI";

    package = lib.mkPackageOption pkgsUnstable "codex" { };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [
      cfg.package
    ];
  };
}
