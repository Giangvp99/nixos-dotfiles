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
