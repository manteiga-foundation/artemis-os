#!/bin/sh
# Keeps the desktop at the Parallels window's own pixel size. Parallels offers the window's size
# as the first DRM mode; Hyprland reads the mode list only at boot, and hyprland.lua reads the size
# itself on every load, so reload whenever the window settles on a new size. Started once by
# hyprland.lua at Hyprland's start; a lock keeps it single.
exec 9> "${XDG_RUNTIME_DIR:-/tmp}/follow-window.lock"
flock -n 9 || exit 0

modes=$(ls /sys/class/drm/card*-Virtual-1/modes 2> /dev/null | head -1)
[ -n "$modes" ] || exit 0
size() { head -1 "$modes"; }

last=$(size)
while sleep 1; do
  now=$(size)
  [ "$now" = "$last" ] && continue
  sleep 1 # a drag resize passes through many sizes: wait until it settles
  [ "$(size)" = "$now" ] || continue
  last=$now
  hyprctl reload > /dev/null
done
