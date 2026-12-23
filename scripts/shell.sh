#!/usr/bin/env bash
# The Artemis shell (shell/) on the VM, from the Mac.
#   scripts/shell.sh start                    copy shell/ over and restart it; prints its warnings
#   scripts/shell.sh call <function> [args]   talk to it, e.g. call moment developing; call play 1
#   scripts/shell.sh errors                   warnings and errors in its log (nothing = clean)
#   scripts/shell.sh shot <png> [x,y wxh]     screenshot (a region in layout pixels), fetched to <png>
# Functions (shell.qml): moment calm|developing|containing, minute N, play N (scenario minutes a
# second, 0 holds), width PX (the header's width under test, 0 = the screen's), zones, start,
# pin true|false (the command card), read; the Glass: still true|false (its swing), glassSize W H
# (0 0 = the screen's), glassMode simulation|processes|memory|processor|uptime,
# glassSpot centre:memory|pid:N|tcp/22|app:ID|action:ID|wing:left, glassDry true|false
# (what would end the session is recorded, not run); the rail: railSpot glass|workspace:N|
# window:0xADDRESS|preview:minimize|preview:restore|preview:maximize|preview:close.
set -euo pipefail
cd "$(dirname "$0")/.."
VM=nixos-vm
SESSION='export XDG_RUNTIME_DIR=/run/user/$(id -u); export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E "^wayland-[0-9]+$" | head -1); export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-);'

case "${1:-}" in
  start)
    rsync -a --delete shell/ "$VM":.config/quickshell/artemis/
    # Started by Hyprland, as at login (home/hypr/start-shell.sh), so it has the session's environment.
    ssh "$VM" "$SESSION hyprctl dispatch 'hl.dsp.exec_cmd(\"sh \$(ls \$HOME/.config/hypr/start-shell.sh /etc/xdg/hypr/start-shell.sh 2>/dev/null | head -1) restart\")' > /dev/null; sleep 3; grep -E 'WARN|ERROR|rror:' ~/.cache/artemis-shell.log || true"
    ;;
  call) shift; ssh "$VM" "$SESSION quickshell ipc -c artemis call artemis $*" ;;
  errors) ssh "$VM" "grep -E 'WARN|ERROR|rror:' ~/.cache/artemis-shell.log || true" ;; # 'screencopy failure': a window closed while the rail showed it; nothing is wrong
  shot)
    region=${3:+-g \"$3 $4\"}
    ssh "$VM" "$SESSION grim $region /tmp/artemis-shot.png" && scp -q "$VM":/tmp/artemis-shot.png "$2" && echo "$2"
    ;;
  *) sed -n 2,9p "$0" ;;
esac
