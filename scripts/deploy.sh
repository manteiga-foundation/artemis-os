#!/usr/bin/env bash
# Push the repo's configuration to the VM (host alias nixos-vm) and apply it.
#   scripts/deploy.sh          Hyprland, terminal and shell (reload and restart, seconds)
#   Install desktop.nix separately, in the disposable target's own configuration.
set -euo pipefail
cd "$(dirname "$0")/.."
VM=nixos-vm
HYPR='export XDG_RUNTIME_DIR=/run/user/$(id -u); export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-);'

if [[ $# != 0 || "${ARTEMIS_LAB:-}" != "$VM" ]]; then
  printf '%s\n' 'Desktop files only. Verify your disposable nixos-vm target, then set ARTEMIS_LAB=nixos-vm. No system switch.' >&2
  exit 2
fi

rsync -a home/hypr/ "$VM":.config/hypr/
rsync -a home/kitty/ "$VM":.config/kitty/
rsync -a home/foot/ "$VM":.config/foot/
ssh "$VM" 'foot -C'
# The shell's own fonts, for everything else that draws text in them (the title bars).
rsync -a shell/fonts/ "$VM":.config/quickshell/artemis/fonts/
ssh "$VM" 'mkdir -p ~/.local/share/fonts && ln -sfn ~/.config/quickshell/artemis/fonts ~/.local/share/fonts/artemis'
ssh "$VM" "$HYPR hyprctl reload >/dev/null; sleep 1; $HYPR hyprctl configerrors"
scripts/shell.sh start
echo "deployed"
