#!/usr/bin/env bash
# Private child of run.sh; refuse any host or interactive desktop.
set -euo pipefail
[[ $HOME == /home/fixture && $XDG_RUNTIME_DIR == /run/user/fixture && -f /lab/windows.json && -z ${WAYLAND_DISPLAY:-} ]] || exit 2
if [[ $# == 0 ]]; then
    mkdir -p "$HOME" "$XDG_RUNTIME_DIR" /etc/xdg /var/lib/dbus /tmp/.X11-unix
    chmod 700 "$XDG_RUNTIME_DIR"
    printf 'fixture:x:%s:%s:Fixture:/home/fixture:/bin/bash\n' "$(id -u)" "$(id -g)" > /etc/passwd
    printf 'fixture:x:%s:\n' "$(id -g)" > /etc/group
    printf '127.0.0.1 localhost artemis-lab\n' >/etc/hosts
    dbus-uuidgen --ensure=/etc/machine-id
    cd "$HOME"
    exec dbus-run-session -- /bin/bash /lab/session.sh private
fi
printf 'output * mode 1440x900\nxwayland disable\n' > sway.conf
sway -c "$HOME/sway.conf" > /out/sway.log 2>&1 &
compositor=$!
sleep 1
kill -0 "$compositor"
SWAYSOCK=$(printf '%s' "$XDG_RUNTIME_DIR"/sway-ipc.*.sock)
WAYLAND_DISPLAY=$(basename "$(printf '%s' "$XDG_RUNTIME_DIR"/wayland-?)")
export SWAYSOCK WAYLAND_DISPLAY
swaymsg -rt get_outputs | jq -e 'length == 1 and .[0].name == "HEADLESS-1" and .[0].rect.width == 1440' >/dev/null
dbus-update-activation-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP
export QT_QUICK_BACKEND=software
# Separate private bus for system clients. Never expose real network profiles,
# connect to the builder's bus or redirect system requests to the session bus.
dbus-daemon --session --address=unix:path=/tmp/test-bus --fork
export DBUS_SYSTEM_BUS_ADDRESS=unix:path=/tmp/test-bus
if [[ $TEST_DESKTOP == 1 ]]; then exec /bin/bash /lab/desktop.sh; fi
quickshell -p /lab/menu >/out/qml.log 2>&1 &
sleep 2
call() { quickshell ipc -p /lab/menu call test "$@"; }
windows() { swaymsg -rt get_tree | jq -c '[.. | objects | select(.pid? != null) | {id,app_id,shell}]'; }
call list > /out/apps.json
failures=0
while read -r action; do
    group=${action%:*}; tool=${action#*:}
    call group "$group"
    sleep .45
    read -r x y <<< "$(call spot "tool:$tool")"
    old=$(windows)
    PYTHONPATH=/lab python3 -c 'import drag, sys; drag.drag(int(sys.argv[1]), int(sys.argv[2]), 0, 0, 1440, 900)' "$x" "$y"
    sleep .4
    state=$(call state)
    expected=$(jq -c --arg key "$action" '.[$key]' /lab/windows.json)
    matched=false
    for _ in $(seq 1 38); do
        win=$(windows | jq -c --argjson old "$old" '. - $old')
        if jq -en --argjson win "$win" --argjson state "$state" --argjson expected "$expected" --arg tool "$tool" '
            $state[1] == $tool and $state[2] == $expected.desktopId and $state[3] == false and
            any($win[]; .shell == "xdg_shell" and .app_id == $expected.mappedAppIds[0])' >/dev/null; then
            matched=true
            break
        fi
        sleep .3
    done
    printf '%s %s %s %s\n' "$matched" "$action" "$state" "$win" | tee -a /out/results.txt
    if [[ $matched != true ]]; then failures=$((failures+1)); fi
    if [[ $tool == calendar ]]; then
        busctl --user --no-pager list | awk '/^org.gnome.evolution.dataserver.(Sources|Calendar)[0-9]+ +[0-9]+ / {print $1; found++} END {exit found != 2}'
    fi
    for n in $(jq -r '.[].id' <<< "$win"); do swaymsg "[con_id=$n] kill" >/dev/null || :; done
    sleep .5
done < <(jq -r 'keys[]' /lab/windows.json)
[[ $(wc -l < /out/results.txt) == 25 && $failures == 0 ]]
