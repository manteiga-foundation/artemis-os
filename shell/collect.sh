#!/usr/bin/env bash
# This machine, as plain text: one snapshot every $1 seconds (default 2). A snapshot is a run of
# sections, "@@ name" and then the lines exactly as the kernel and the system's own tools print
# them, closed by "@@ end". The shell runs this and world/machine.mjs reads it; nothing here
# interprets anything. "@@ listen-read" and "@@ failed-read" say that the tool answered, so that an
# empty list is not taken for silence. What changes slowly goes out on the first turn and on every
# fifth.
#   collect.sh 2         while the Glass is in view
#   collect.sh 10 light  while windows cover it: enough for the header's watch, no process list
# The journal is counted here, not passed on: no message, name or address leaves this script.
every=${1:-2}
light=${2:-}
proc=/proc
turn=0
journal() {
  now=$(date +%s)
  echo "@@ journal"
  # Only an account that may read the system journal (wheel, systemd-journal) can answer for it.
  if journalctl --system -n 1 -q -o cat _PID=1 2>/dev/null | grep -q .; then echo "readable yes"; else echo "readable no"; fi
  start=$(loginctl show-session "$XDG_SESSION_ID" -p Timestamp --value 2>/dev/null)
  [ -n "$start" ] && echo "since $(date -d "$start" +%s 2>/dev/null)"
  journalctl --system -q --no-pager -o short-unix --since "@$((now - 3600))" 2>/dev/null \
    | awk '{ n[int($1 / 60)]++ } END { for (k in n) if (k > 0) print "m", k, n[k] }'
  journalctl --system -q --no-pager -o short-unix -p err --since "@$((now - 3600))" 2>/dev/null \
    | awk '{ n[int($1 / 60)]++ } END { for (k in n) if (k > 0) print "e", k, n[k] }'
  # Refused sign-ins of the last day: at the machine, by ssh, sudo or the lock. The lock is the operator's
  # own program, so what it is told is in the operator's journal: this one asks for both.
  journalctl -q --no-pager -o short-unix --since "@$((now - 86400))" SYSLOG_FACILITY=4 SYSLOG_FACILITY=10 \
    -g 'authentication failure|Failed (password|publickey|keyboard)|Invalid user' 2>/dev/null \
    | awk '{ t = int($1); if (t > 0 && t != last && n++ < 200) print "r", t; last = t }'
}
# The firewall by any of its services: NixOS keeps it in `firewall`, or in `nftables` where that is chosen.
firewall() {
  states=$(systemctl is-active firewall nftables firewalld ufw 2>/dev/null)
  case " $(echo $states) " in "  ") ;; *" active "*) echo active ;; *) echo inactive ;; esac
}
while :; do
  echo "@@ time"; date +%s.%N | cut -c1-14
  echo "@@ every"; echo "$every"
  echo "@@ self"; echo $$
  echo "@@ stat"; grep '^cpu' /proc/stat
  echo "@@ meminfo"; grep -E '^(MemTotal|MemAvailable|SwapTotal|SwapFree):' /proc/meminfo
  echo "@@ net"; tail -n +3 /proc/net/dev
  echo "@@ load"; cat /proc/loadavg
  echo "@@ uptime"; cat /proc/uptime
  if [ -z "$light" ]; then
    # A program chooses its own name, line breaks included: one record a file, and one line a record.
    echo "@@ procs"; grep -ahzs '' "$proc"/[0-9]*/stat | tr '\n\0' ' \n'
    echo "@@ owners"; stat -c '%n %U' /proc/[0-9]* 2>/dev/null
  fi
  echo "@@ listen"; ss -Hltnu 2>/dev/null && echo "@@ listen-read"
  echo "@@ peers"; ss -Htn state established 2>/dev/null
  if [ $((turn % 5)) -eq 0 ]; then
    echo "@@ disks"; df -B1 --output=source,fstype,size,used,target 2>/dev/null | tail -n +2
    echo "@@ sessions"; loginctl list-sessions --no-legend 2>/dev/null
    echo "@@ failed"; systemctl --failed --no-legend --plain 2>/dev/null && echo "@@ failed-read"
    echo "@@ identity"
    echo "host $(hostname)"
    echo "kernel $(uname -r)"
    ( . /etc/os-release 2>/dev/null; echo "os $PRETTY_NAME" )
    echo "generation $(readlink /nix/var/nix/profiles/system 2>/dev/null)"
    echo "firewall $(firewall)"
    echo "user $(id -un)"
    echo "page $(getconf PAGESIZE)"
  fi
  # About twice a minute at either pace.
  if [ $((turn * every % 30)) -lt "$every" ]; then journal; fi
  echo "@@ end"
  turn=$((turn + 1))
  sleep "$every"
done
