{ config, lib, pkgs, ... }:
let
  cfg = config.services.dbus;
  upstream = pkgs.makeDBusConf.override {
    inherit (cfg) apparmor;
    dbus = cfg.dbusPackage;
    suidHelper = "${config.security.wrapperDir}/dbus-daemon-launch-helper";
    serviceDirectories = cfg.packages;
  };

  # Keep all policy includes. Drop a search directory only when every
  # activation file is already available through the system profile.
  deduplicated = pkgs.runCommand "boxes-dbus-config" { } ''
    mkdir "$out"
    cp ${upstream}/*.conf "$out/"
    for scope in system session; do
      file="$out/$scope.conf"
      subdir=services
      if [[ $scope == system ]]; then subdir=system-services; fi
      profile="${config.system.path}/share/dbus-1/$subdir"
      for package in ${lib.escapeShellArgs (map toString cfg.packages)}; do
        dir="$package/share/dbus-1/$subdir"
        # standard_session_servicedirs already searches XDG_DATA_DIRS.
        if [[ $scope == system && $dir == "$profile" ]]; then continue; fi
        for service in "$dir"/*.service; do
          [[ -e $service ]] || continue
          [[ $service -ef "$profile/$(basename "$service")" ]] || continue 2
        done
        sed -i "s|<servicedir>$dir</servicedir>||g" "$file"
      done
    done
  '';
in
{
  environment.etc."dbus-1".source = lib.mkForce deduplicated;
  systemd.services.dbus-broker.restartTriggers = [ deduplicated ];
  systemd.user.services.dbus-broker.restartTriggers = [ deduplicated ];
}
