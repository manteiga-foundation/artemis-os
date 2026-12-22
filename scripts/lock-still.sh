#!/bin/sh
# Takes the lock screen's background (home/hypr/lock.png) from the greeter's own picture, so the two
# are one. Run on a machine whose session is at 2560x1600, with the desktop in view:
#   sh scripts/lock-still.sh <host>
set -eu
host=${1:-nixos-vm}
cd "$(dirname "$0")/.."
ssh "$host" 'export XDG_RUNTIME_DIR=/run/user/$(id -u) WAYLAND_DISPLAY=wayland-1 QML_IMPORT_PATH=/run/current-system/sw/lib/qt-6/qml
ARTEMIS_GREETER_STILL=1 quickshell -p "$HOME/.config/quickshell/artemis/greeter.qml" >/tmp/still.log 2>&1 & p=$!
sleep 5; grim /tmp/lock.png; kill $p'
scp -q "$host:/tmp/lock.png" home/hypr/lock.png
