#!/bin/sh
# Windows that close while the Glass draws them: does the shell stay up? Run on the machine under
# test, in its session. Prints how many times the shell had gone. Only windows opened here are closed.
#   sh closing.sh 25
rounds=${1:-25}
export XDG_RUNTIME_DIR=/run/user/$(id -u)
export WAYLAND_DISPLAY=wayland-1
export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-)
shell() { quickshell list --all 2>/dev/null | awk '/Process ID/ { print $3; exit }'; }
begin() { for d in "$HOME/.config" /etc/xdg; do [ -r "$d/hypr/start-shell.sh" ] && { sh "$d/hypr/start-shell.sh" >/dev/null 2>&1 & break; }; done; sleep 5; }
[ -n "$(shell)" ] || begin
gone=0
n=0
while [ $n -lt "$rounds" ]; do
  n=$((n + 1))
  before=$(shell)
  hyprctl dispatch 'hl.dsp.focus({ workspace = 93 })' >/dev/null
  for k in 1 2 3; do
    hyprctl dispatch 'hl.dsp.exec_cmd("kitty --class artemis-test-closing", { workspace = "91 silent" })' >/dev/null
  done
  sleep 1.6
  quickshell ipc -c artemis call artemis glassMode work >/dev/null 2>&1
  sleep 0.8
  pids=$(hyprctl clients | awk '/class: / { mine = ($2 == "artemis-test-closing") } /pid: / && mine { print $2 }')
  [ -n "$pids" ] && kill $pids
  sleep 1.2
  after=$(shell)
  if [ "$before" != "$after" ]; then
    gone=$((gone + 1))
    [ -n "$after" ] || begin
  fi
done
echo "gone $gone of $rounds"
