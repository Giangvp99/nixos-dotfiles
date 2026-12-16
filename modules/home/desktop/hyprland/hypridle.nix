{ config
, lib
, ...
}:

let
  cfg = config.my.desktop.hyprland;
in
{
  config = lib.mkIf cfg.enable {
    home.packages = [ config.services.hypridle.package ];
    services.hypridle = {
      enable = true;

      settings = {
        general = {
          lock_cmd = "pidof hyprlock || hyprlock";

          before_sleep_cmd =
            "loginctl lock-session";

          after_sleep_cmd =
            "hyprctl dispatch dpms on";

          ignore_dbus_inhibit = false;
        };

        listener = [
          {
            timeout = 300;
            on-timeout =
              "brightnessctl -s set 20%";

            on-resume =
              "brightnessctl -r";
          }
          {
            timeout = 600;
            on-timeout =
              "loginctl lock-session";
          }
          {
            timeout = 660;
            on-timeout =
              "hyprctl dispatch dpms off";

            on-resume =
              "hyprctl dispatch dpms on";
          }
          {
            timeout = 1800;
            on-timeout =
              "systemctl suspend";
          }
        ];
      };
    };
  };
}
