#!/usr/bin/env bash
# This machine, as plain text: one snapshot every $1 seconds (default 2). A snapshot is a run of
# sections, "@@ name" and then the lines exactly as the kernel and the system's own tools print
# them, closed by "@@ end". The shell runs this while the Glass is in view and world/machine.mjs
# reads it; nothing here interprets anything. What changes slowly goes out on the first turn and
# on every fifth.
every=${1:-2}
turn=0
while :; do
  echo "@@ time"; date +%s.%N | cut -c1-14
  echo "@@ self"; echo $$
  echo "@@ stat"; grep '^cpu' /proc/stat
  echo "@@ meminfo"; grep -E '^(MemTotal|MemAvailable|SwapTotal|SwapFree):' /proc/meminfo
  echo "@@ net"; tail -n +3 /proc/net/dev
  echo "@@ load"; cat /proc/loadavg
  echo "@@ uptime"; cat /proc/uptime
  echo "@@ procs"; cat /proc/[0-9]*/stat 2>/dev/null
  echo "@@ owners"; stat -c '%n %U' /proc/[0-9]* 2>/dev/null
  echo "@@ listen"; ss -Hltnu 2>/dev/null
  echo "@@ peers"; ss -Htn state established 2>/dev/null
  if [ $((turn % 5)) -eq 0 ]; then
    echo "@@ disks"; df -B1 --output=source,fstype,size,used,target 2>/dev/null | tail -n +2
    echo "@@ sessions"; loginctl list-sessions --no-legend 2>/dev/null
    echo "@@ failed"; systemctl --failed --no-legend --plain 2>/dev/null
    echo "@@ identity"
    echo "host $(hostname)"
    echo "kernel $(uname -r)"
    ( . /etc/os-release 2>/dev/null; echo "os $PRETTY_NAME" )
    echo "generation $(readlink /nix/var/nix/profiles/system 2>/dev/null)"
    echo "firewall $(systemctl is-active firewall 2>/dev/null)"
    echo "user $(id -un)"
    echo "page $(getconf PAGESIZE)"
  fi
  echo "@@ end"
  turn=$((turn + 1))
  sleep "$every"
done
