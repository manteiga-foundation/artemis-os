#!/usr/bin/env bash
# Only under session.sh, with a private runtime, bus, home and compositor.
set -euo pipefail
[[ $HOME == /home/fixture && $XDG_RUNTIME_DIR == /run/user/fixture && -f /lab/windows.json && $TEST_DESKTOP == 1 ]] || exit 2
unset QT_QUICK_BACKEND
export QSG_RHI_BACKEND=opengl
# Mirror only the XDG search tree. Remove a real desktop link from the
# private copy rather than relying on a newly created override directory.
mkdir -p "$HOME/.local/share/applications" "$HOME/profile/share/applications"
for path in /run/current-system/sw/share/*; do
    if [[ ${path##*/} != applications ]]; then ln -s "$path" "$HOME/profile/share/"; fi
done
ln -s /run/current-system/sw/share/applications/* "$HOME/profile/share/applications/"
export XDG_DATA_DIRS=$HOME/profile/share
dbus-update-activation-environment XDG_DATA_DIRS
call() { quickshell ipc -p /source call artemis "$@"; }
click() { PYTHONPATH=/lab python3 -c 'import drag, sys; drag.drag(int(sys.argv[1]), int(sys.argv[2]), 0, 0, 1440, 900)' "$1" "$2"; }
start_shell() {
    quickshell -p /source >>/out/desktop.log 2>&1 &
    shell_pid=$!
    for _ in $(seq 1 40); do
        sleep .5
        if call read 2>/dev/null | jq -e '.glass.ready and .glass.live' >/dev/null; then return 0; fi
    done
    return 1
}
window() {
    for _ in $(seq 1 40); do
        sleep .3
        win=$(swaymsg -rt get_tree | jq -r --arg id "$1" '.. | objects | select(.app_id? == $id) | .id' | sort -n | tail -1)
        if [[ -n $win ]]; then printf 'Window: %s (%s)\n' "$1" "$win"; return 0; fi
    done
    printf 'No window for %s\n' "$1" >&2
    return 1
}
close_window() { swaymsg "[con_id=$win] kill" >/dev/null; sleep 1; }
start_shell
call moment calm
sleep 1
# Test the real footer without allowing a session command to run. The
# compositor, system bus and home are private even if a regression occurs.
call glassDry true
for action in lock signout restart shutdown; do
    call start
    call group office
    sleep .7
    read -r x y <<< "$(call spot "power:$action")"
    click "$((14 + x))" "$((46 + y))"
    if [[ $action != lock ]]; then
        call read | jq -e --arg id "$action" '.startOpen and .glass.done != $id'
        if [[ $action == restart ]]; then grim /out/confirm.png; fi
        sleep .65
        click "$((14 + x))" "$((46 + y))"
    fi
    sleep .5
    call read | jq -e --arg id "$action" '(.startOpen | not) and .glass.done == $id'
    printf 'Dry run: %s\n' "$action"
done
left=$(call zones | jq -er '.system[0] + 14')
for pair in 11:org.pulseaudio.pavucontrol 41:nwg-look; do
    click "$((left + ${pair%:*}))" 23
    window "${pair#*:}"
    call read | jq -e --arg id "${pair#*:}" '.glass.opened == $id and (.startOpen | not)'
    close_window
done
# One virtual keyboard through the whole interaction, including shortcuts.
call apps
sleep 1
wtype -s 400 -d 100 'calculator' -s 400 -M ctrl -k p -m ctrl -s 400 -k Return -s 400
window org.gnome.Calculator
close_window
pins=$HOME/.config/artemis/pins.ini
grep -q 'org.gnome.Calculator' "$pins"
if grep -q 'calculator' "$pins"; then exit 1; fi
kill "$shell_pid"
wait "$shell_pid" || :
start_shell
sleep 1
read -r x y <<< "$(call railSpot pin:org.gnome.Calculator)"
click "$x" "$y"
window org.gnome.Calculator
close_window
printf 'Restored Calculator from the rail after shell restart.\n'
# Remove and restore the profile's desktop link, never the executable.
mask=$XDG_DATA_DIRS/applications/org.gnome.Calculator.desktop
mv "$mask" "$HOME/masked-entry"
for _ in $(seq 1 20); do
    sleep .4
    if [[ -z $(call railSpot pin:org.gnome.Calculator) ]]; then break; fi
done
[[ -z $(call railSpot pin:org.gnome.Calculator) ]] || { echo 'Stale pin'; exit 1; }
mv "$HOME/masked-entry" "$mask"
for _ in $(seq 1 20); do
    sleep .4
    if [[ -n $(call railSpot pin:org.gnome.Calculator) ]]; then break; fi
done
[[ -n $(call railSpot pin:org.gnome.Calculator) ]] || { echo 'Missing pin'; exit 1; }
printf 'Pin disappeared and returned with the desktop entry.\n'
# A real offline edit: compare bytes on disk, then reopen it from Files.
umask 077
printf 'offline fixture\n' > "$HOME/reference.txt"
vim -Nu NONE -i NONE -n -es reference.txt -c 'call setline(1, "handover saved")' -c 'wq'
test "$(stat -c %a reference.txt)" = 600
printf 'offline fixture\n' > "$HOME/shift.txt"
gnome-text-editor "$HOME/shift.txt" >/out/editor.log 2>&1 &
window org.gnome.TextEditor
wtype -s 900 -M ctrl -k a -m ctrl -s 100 -d 60 'handover saved' -M ctrl -k s -m ctrl -s 800
grep -qx 'handover saved' "$HOME/shift.txt"
test "$(stat -c %a shift.txt)" = 600
test "$(<shift.txt)" = "$(<reference.txt)"
printf 'Vim and Text Editor preserved owner-only permissions.\n'
close_window
nautilus --select "$HOME/shift.txt" >/out/files.log 2>&1 &
window org.gnome.Nautilus
grim /out/fixture.png
wtype -s 1000 -k Return -s 500
window org.gnome.TextEditor
swaymsg -rt get_tree | jq -e 'any(.. | objects; .app_id? == "org.gnome.TextEditor" and (.name | contains("shift.txt")))'
printf 'Edited, saved and reopened shift.txt through Files.\n'
# A terminal window is not proof of a working kernel. Use a synthetic
# notebook, no server or saved code and no credentials in the test output.
python3 - <<'PY'
import nbformat, nbclient
nb = nbformat.v4.new_notebook(cells=[nbformat.v4.new_code_cell('print(13 + 29)')])
nbclient.NotebookClient(nb, timeout=30, kernel_name='python3').execute()
assert nb.cells[0].outputs[0].text.strip() == '42'
print('Executed a local notebook cell offline.')
PY
