{ config
, lib
, pkgs
, ...
}:

let
  cfg = config.my.services.backup;
  r = cfg.restic;
in
{
  options.my.services.backup = {
    enable = lib.mkEnableOption "backup tooling";

    packagesOnly = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Install backup tools without configuring backup jobs.";
    };

    restic = {
      repository = lib.mkOption { type = lib.types.str; default = ""; };
      passwordFile = lib.mkOption { type = lib.types.str; default = ""; };
      paths = lib.mkOption { type = lib.types.listOf lib.types.str; default = [ ]; };
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = with pkgs; [ restic borgbackup rclone ];

    assertions = [
      {
        assertion = cfg.packagesOnly || (
          r.paths != [ ]
            && lib.all (path: lib.hasPrefix "/" path && path != "/")
            ([ r.repository r.passwordFile ] ++ r.paths)
        );
        message = "Manual Restic backups require absolute repository, passwordFile and source paths.";
      }
    ];

    services.restic.backups.nixos = lib.mkIf (!cfg.packagesOnly) {
      inherit (r) repository passwordFile paths;
      initialize = false;
      timerConfig = null;
      exclude = map (name: "${config.my.paths.repository}/${name}") [
        "result"
        "result-*"
        ".aws"
        ".codex"
        ".agents"
      ];
    };
  };
}
