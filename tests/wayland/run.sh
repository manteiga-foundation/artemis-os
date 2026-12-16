#!/usr/bin/env bash
# Run only on a verified Linux lab builder. The host desktop is never a fallback.
# Usage: bash tests/wayland/run.sh /absolute/path/to/bundle /absolute/path/to/pin
set -euo pipefail
umask 077
bundle=$(realpath -e "${1:?Nix lab bundle required}")
pin=$(realpath -e "${2:?pinned nixpkgs tree required}")
root=$(cd "$(dirname "$0")/../.." && pwd)
sw=$bundle/system/sw
test -x "$sw/bin/quickshell" && test -x "$sw/bin/python3" && test -s "$bundle/shell/AppLauncher.qml" || exit 2
lab=$(mktemp -d "$PWD/menu-test.XXXXXXXX")
printf 'Local evidence: %s\n' "$lab"
mkdir "$lab/out"
cp -rL "$bundle/shell" "$lab/menu"
chmod u+w "$lab/menu"
# Copy into a new writable directory instead of editing the immutable store.
install -m 600 "$root/tests/wayland/MenuTest.qml" "$lab/menu/shell.qml"
cp "$root/tests/drag.py" "$root/tests/wayland/session.sh" "$root/generations/2/windows.json" "$lab/"
cp "$root/tests/wayland/desktop.sh" "$lab/"
for name in sway jq bubblewrap wtype; do
    nix-build -I "nixpkgs=$pin" '<nixpkgs>' -A "$name" -o "$lab/$name" >/dev/null
done
# Only a private output directory is writable outside the transient namespaces.
exec "$lab/bubblewrap/bin/bwrap" --unshare-all --die-with-parent --new-session --hostname artemis-lab --clearenv \
    --ro-bind /nix/store /nix/store --proc /proc --dev /dev --tmpfs /tmp --tmpfs /run --tmpfs /home \
    --ro-bind "$bundle/system" /run/current-system --ro-bind /run/opengl-driver /run/opengl-driver \
    --ro-bind "$bundle/system/etc/fonts" /etc/fonts --ro-bind "$bundle/system/etc/dbus-1" /etc/dbus-1 \
    --ro-bind "$bundle/system/etc/zoneinfo" /etc/zoneinfo --symlink /etc/zoneinfo/Etc/UTC /etc/localtime \
    --setenv TZDIR /etc/zoneinfo --setenv TZ Etc/UTC \
    --ro-bind "$bundle/system/etc/xdg/mimeapps.list" /etc/xdg/mimeapps.list \
    --ro-bind "$bundle/system/etc/os-release" /etc/os-release --ro-bind "$sw/bin/bash" /bin/bash --symlink bash /bin/sh \
    --ro-bind "$sw/bin/env" /usr/bin/env --ro-bind "$lab" /lab --bind "$lab/out" /out --ro-bind "$bundle/shell" /source \
    --setenv USER fixture --setenv LOGNAME fixture --setenv HOME /home/fixture --setenv SHELL /bin/bash \
    --setenv PATH /run/current-system/sw/bin:/lab/sway/bin:/lab/jq-bin/bin:/lab/jq/bin:/lab/wtype/bin \
    --setenv TEST_DESKTOP "${TEST_DESKTOP:-0}" \
    --setenv XDG_RUNTIME_DIR /run/user/fixture --setenv XDG_DATA_DIRS /run/current-system/sw/share --setenv XDG_CONFIG_DIRS /etc/xdg \
    --setenv LANG C.UTF-8 --setenv XDG_SESSION_TYPE wayland --setenv QML_IMPORT_PATH /run/current-system/sw/lib/qt-6/qml \
    --setenv LIBGL_ALWAYS_SOFTWARE 1 --setenv WLR_BACKENDS headless --setenv WLR_LIBINPUT_NO_DEVICES 1 --setenv WLR_RENDERER pixman \
    --setenv NIXOS_OZONE_WL 1 --setenv GDK_BACKEND wayland --setenv QT_QPA_PLATFORM wayland --setenv MOZ_ENABLE_WAYLAND 1 \
    --setenv XDG_CURRENT_DESKTOP sway --setenv GSK_RENDERER cairo --setenv LP_NUM_THREADS 2 --setenv NO_AT_BRIDGE 1 \
    /bin/bash /lab/session.sh 2>"$lab/out/diagnostics.log"
