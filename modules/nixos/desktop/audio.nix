{ config
, lib
, ...
}:

let
  cfg = config.my.desktop.audio;
in
{
  options.my.desktop.audio.enable =
    lib.mkEnableOption "PipeWire audio";

  config = lib.mkIf cfg.enable {
    services.pulseaudio.enable = false;
    security.rtkit.enable = true;

    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      wireplumber.enable = true;
      pulse.enable = true;
    };
  };
}
