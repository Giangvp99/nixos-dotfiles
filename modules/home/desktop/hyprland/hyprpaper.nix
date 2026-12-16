{ config
, lib
, ...
}:

let
  cfg = config.my.desktop.hyprland;
in
{
  config = lib.mkIf cfg.enable {
    home.packages = [ config.services.hyprpaper.package ];
    services.hyprpaper = {
      enable = true;

      settings = {
        ipc = true;
        splash = false;

        wallpaper = [
          {
            monitor = "eDP-1";
            path = "${./config/wallpaper.jpg}";
            fit_mode = "cover";
          }
        ];
      };
    };
  };
}
