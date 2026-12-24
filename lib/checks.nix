{ pkgs, self, treefmtEval, hosts, referenceHosts }:

let
  hostDirs = builtins.attrNames (pkgs.lib.filterAttrs
    (_: kind: kind == "directory")
    (builtins.readDir ../hosts));
  registered = builtins.attrNames hosts ++ referenceHosts;

  check = name: tools: script:
    pkgs.runCommand name { nativeBuildInputs = tools; } ''
      set -euo pipefail
      export HOME="$TMPDIR"
      cd ${self}
      ${script}
      touch "$out"
    '';
in
{
  formatting = treefmtEval.config.build.check self;
  profile-matrix =
    let
      verify = name:
        let
          system = self.nixosConfigurations.${name}.config;
          account = if laptop then "ntgiang" else "jj";
          home = system.home-manager.users.${account};
          apps = home.my.programs;
          idleActions = map (listener: listener.on-timeout) home.services.hypridle.settings.listener;
          laptop = name == "j4n9-hplaptop";
          boxes = name == "j4n9-boxes";
          fullApps = [
            "chrome"
            "telegram"
            "viber"
            "onlyoffice"
            "keepass"
            "media"
            "shotcut"
            "journalismTools"
            "virt-manager"
            "vscode"
          ];
        in
        if home.i18n.inputMethod.enable
          && home.home.username == account
          && home.services.hypridle.enable
          && (if laptop then
          builtins.elem "systemctl suspend" idleActions
            && builtins.elem "hyprctl dispatch dpms off" idleActions
        else idleActions == [ "loginctl lock-session" ])
          && system.my.services.maintenance.checkUser == account
          && builtins.elem account system.my.core.nix.trustedUsers
          && (!boxes || (system.services.displayManager.sddm.enable
          && system.services.displayManager.defaultSession == "hyprland-uwsm"))
          && home.i18n.inputMethod.type == "fcitx5"
          && builtins.elem pkgs.qt6Packages.fcitx5-unikey home.i18n.inputMethod.fcitx5.addons
          && apps.brave.enable && apps.codex.enable && apps.nixvim.enable
          && home.my.desktop.hyprland.enable && system.programs.hyprland.enable
          && (home.my.desktop.plasma.enable or false) == laptop
          && system.services.desktopManager.plasma6.enable == laptop
          && builtins.all (app: (apps.${app}.enable or false) == laptop) fullApps
          && (system.my.security.secrets.enable or false) == (!boxes)
          && (system.my.services.bravePolicy.enable or false) == (!boxes)
          && (system.services.restic.backups ? nixos) == boxes
          && (name != "j4n9-proxmox" || system.services.greetd.enable)
        then true
        else throw "Unexpected profile selection on ${name}";
    in
    assert builtins.all verify [ "j4n9-boxes" "j4n9-proxmox" "j4n9-hplaptop" ];
    pkgs.runCommand "profile-matrix" { } "touch $out";

  host-registry =
    if builtins.sort builtins.lessThan registered == hostDirs then
      pkgs.runCommand "host-registry" { } "touch $out"
    else
      throw "Host registry mismatch: compare hosts and referenceHosts in flake.nix with hosts/";

  lua-syntax = check "lua-syntax" [ pkgs.lua5_4 ] ''
    find . -type f -name '*.lua' -print0 | xargs -0 -r -n1 luac -p
  '';

  hyprland-unit-tests = check "hyprland-unit-tests" [ pkgs.lua5_4 ] ''
    lua dots/hypr/tests/modes.lua
    lua dots/hypr/tests/environment.lua
  '';

  qml-syntax = check "qml-syntax" [ pkgs.qt6.qtdeclarative ] ''
    export LC_ALL=C.UTF-8
    find . -type f -name '*.qml' -print0 | xargs -0 -r -n1 qmlformat >/dev/null
  '';

  python-syntax = check "python-syntax" [ pkgs.python3 ] ''
    python3 -B - <<'PY'
    from pathlib import Path
    for path in Path(".").rglob("*.py"):
        compile(path.read_bytes(), str(path), "exec")
    PY
  '';

  shellcheck = check "shellcheck" [ pkgs.shellcheck ] ''
    find . -type f -name '*.sh' -print0 | xargs -0 -r shellcheck
  '';
}
