#!/bin/sh
set -eu
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R "${1:-$(dirname "$0")/..}" "$tmp/tree"
cp "$(dirname "$0")/${HARNESS:-PerformanceHarness.inc}" "$tmp/tree/shell.qml"
export XDG_RUNTIME_DIR="$tmp" XDG_STATE_HOME="$tmp/state" HOME="$tmp"
export QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=software
unset WAYLAND_DISPLAY HYPRLAND_INSTANCE_SIGNATURE
timeout 240 dbus-run-session -- sh <<'SH'
    qs --no-color -p "$XDG_RUNTIME_DIR/tree" &
    pid=$!
    while kill -0 "$pid" 2>/dev/null; do
        grep -E "^(Pss|Private_Dirty|Rss):" "/proc/$pid/smaps_rollup" || :
        sleep 2
    done
    wait "$pid"
SH
