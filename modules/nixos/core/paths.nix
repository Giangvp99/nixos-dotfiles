{ config, lib, ... }:
{
  options.my.paths = {
    repository = lib.mkOption {
      type = lib.types.addCheck lib.types.str (path:
        lib.hasPrefix "/" path && lib.all (part: !builtins.elem part [ "" "." ".." ])
          (lib.tail (lib.splitString "/" path)));
      default = "/etc/nixos";
      description = "Absolute checkout directory, without a trailing slash.";
    };
    dots = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = "${config.my.paths.repository}/dots";
    };
  };
}
