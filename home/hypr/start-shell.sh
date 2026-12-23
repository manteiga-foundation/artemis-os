#!/bin/sh
# Start the Artemis shell (Quickshell), one instance. Its config is ~/.config/quickshell/artemis when
# the operator keeps a copy there, else the system's in /etc/xdg.
#   start-shell.sh            at login (hyprland.lua): does nothing when it already runs
#   start-shell.sh restart    after a deploy
# Its log: ~/.cache/artemis-shell.log
# The pattern is anchored on the binary's own path: a bare name would also match any command
# line that mentions it (this script's, an ssh session's).
P='^[^ ]*quickshell[^ ]* -c artemis' # and not the lock, which is a process of its own
if [ "${1:-}" = restart ]; then
    pkill -u "$(id -u)" -f "$P"
    while pgrep -u "$(id -u)" -f "$P" > /dev/null; do sleep 0.1; done
fi
pgrep -u "$(id -u)" -f "$P" > /dev/null && exit 0 # another account's shell is not this one
mkdir -p "$HOME/.cache"
# The shell watches this folder for applications the operator adds, if it is there when it starts.
mkdir -p "${XDG_DATA_HOME:-$HOME/.local/share}/applications"
# A copy in the home brings its own fonts for everything else that draws text in them (the title
# bars). The system's are installed by nixos/desktop.nix.
if [ -d "$HOME/.config/quickshell/artemis/fonts" ]; then
    mkdir -p "$HOME/.local/share/fonts"
    ln -sfn "$HOME/.config/quickshell/artemis/fonts" "$HOME/.local/share/fonts/artemis"
fi
# Qt Quick 3D (the Glass's hologram) is the system's (nixos/desktop.nix); its QML modules are not
# on Quickshell's own import path.
export QML_IMPORT_PATH=/run/current-system/sw/lib/qt-6/qml
# Hyprland marks what it starts so its first window opens on the workspace it was started from.
# The shell has no window of its own, so the first application opened from it would take that
# mark and open on the workspace of the login, not the one in view.
unset HL_INITIAL_WORKSPACE_TOKEN
# The palette for Qt applications (nixos/appearance.nix) is theirs; the shell draws its own, and hands
# this back to what it opens (AppLauncher.qml).
export ARTEMIS_QT_THEME="${QT_QPA_PLATFORMTHEME:-}"
unset QT_QPA_PLATFORMTHEME QT_STYLE_OVERRIDE
# On a large screen the shell is drawn a quarter larger, and so is the pointer (hyprland.lua).
across=$(hyprctl monitors | awk '/^\t[0-9]+x[0-9]+@/ { split($1, a, "x"); w = a[1] } /scale:/ { print int(w / $2); exit }')
if [ "${across:-0}" -ge 2560 ]; then
    export QT_SCALE_FACTOR=1.25
    hyprctl setcursor Artemis 40 > /dev/null
else
    unset QT_SCALE_FACTOR
    hyprctl setcursor Artemis 32 > /dev/null
fi

# The shell is the desktop: if it falls it is brought back, its last words kept beside the log. Asked
# to stop (a restart, the end of the session) it stays down, and three falls in a minute are left
# for somebody to look at.
falls=0
while :; do
    began=$(date +%s)
    quickshell -c artemis > "$HOME/.cache/artemis-shell.log" 2>&1
    status=$?
    case $status in 0 | 130 | 143) exit 0 ;; esac
    [ -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ] || exit 0
    cp "$HOME/.cache/artemis-shell.log" "$HOME/.cache/artemis-shell.last.log"
    [ $(($(date +%s) - began)) -ge 60 ] && falls=0
    falls=$((falls + 1))
    [ $falls -ge 3 ] && exit 1
    sleep 0.5
done
