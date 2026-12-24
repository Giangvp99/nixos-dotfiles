{ pkgs, ... }:
{
  imports = [
    ../../profiles/home/base.nix
    ../../profiles/home/development.nix
    ../../profiles/home/hyprland.nix
    ../../profiles/home/vietnamese-input.nix
    ../../profiles/home/browser.nix
  ];

  my.desktop.hyprland.lockOnlyOnIdle = true;

  # The authentication agent is non-dumpable, so the portal cannot inspect its root.
  systemd.user.services.polkit-kde-agent.Service.Environment = [
    "QT_NO_XDG_DESKTOP_PORTAL=1"
  ];

  xdg.configFile."autostart/nm-applet.desktop".source = pkgs.runCommand "nm-applet-wayland.desktop" { } ''
    substitute ${pkgs.networkmanagerapplet}/etc/xdg/autostart/nm-applet.desktop "$out" \
      --replace-fail "Exec=nm-applet" "Exec=env GDK_BACKEND=x11,wayland nm-applet --indicator"
  '';

  # The user profile already exports activation files via XDG_DATA_DIRS.
  services.mako.package = null;
  home.packages = [ pkgs.mako ];
  home.extraProfileCommands = ''
    cd "$out/share/dbus-1/services"
    mv fr.emersion.mako.service org.freedesktop.Notifications.service
    mv org.kde.dolphin.FileManager1.service org.freedesktop.FileManager1.service
  '';
}
