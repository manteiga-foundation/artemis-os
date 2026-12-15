#!/usr/bin/env bash
# Screenshot of the VM desktop, copied to the Mac. Usage: scripts/shot.sh [out.png]
set -euo pipefail
OUT="${1:-${TMPDIR:-/tmp}/artemis-os-shot.png}"
ssh nixos-vm 'export XDG_RUNTIME_DIR=/run/user/$(id -u); export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E "^wayland-[0-9]+$" | head -1); grim /tmp/shot.png'
scp -q nixos-vm:/tmp/shot.png "$OUT"
echo "$OUT"
