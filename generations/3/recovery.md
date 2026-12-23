# Upgrade, rollback and restore

## Before upgrading

Take a snapshot of the machine and a copy of your home. This is a desktop module for a NixOS machine you already administer. It is not an installer.

1. Read the two breaking changes in the [changelog](CHANGELOG.md).
2. Keep your own `configuration.nix`, hardware profile, accounts and `system.stateVersion`. Import `nixos/desktop.nix` and remove your own greetd, Plymouth and dconf desktop defaults, or override them on purpose.
3. Build first with `nixos-rebuild build` and compare. Then `nixos-rebuild boot` and restart.
4. If Generation 2 or earlier was copied into your home, move `~/.config/hypr`, `~/.config/kitty`, `~/.config/foot` and `~/.config/quickshell/artemis` aside. Until you do, those copies hide the new desktop.

## Going back

Choose the previous entry in the boot menu, or run `nixos-rebuild switch --rollback`. The desktop's files are part of the system from this generation on, so they follow. If you moved home copies aside, put them back to see the earlier desktop.

## Rehearsed on a disposable guest

| Rehearsal | Result |
| --- | --- |
| Install on an empty disk with `nixos-install`, start, sign in | Passed |
| Upgrade in place through several system generations | Passed |
| Roll back one system generation and forward again | `/etc/xdg` followed both ways |
| Sign in with an empty home | Desktop, palette links and application folder created |
| Restore a saved home: 13 files by SHA-256; owners, modes and links of 37 entries | Equal |
| The operator's own GTK colour sheet across a sign-in | Kept, not replaced |
| Remove and restore the pin file | No pins, then the same two, by hash and on screen |

Files the desktop keeps in the home: `~/.config/artemis/pins.ini`, `~/.config/artemis/watch.ini` (doors marked as expected) and `~/.cache/artemis-shell.log`. The last name used at the greeter is in `/var/cache/artemis-greeter`.

An appearance tool such as nwg-look writes its own colour sheet to `~/.config/gtk-4.0/gtk.css`. The desktop leaves it alone from then on. To return to the Artemis palette, remove that file and sign in again.

## Not rehearsed

An interrupted upgrade, an encrypted disk, suspend and resume, more than one display, x86-64. An upgrade from an earlier installation was done once, on the maintainer's own machine, by moving the home copies aside.
