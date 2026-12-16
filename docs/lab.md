# Lab guide

To try the desktop without changing an installed system, follow the [Generation 2 ARM64 live ISO guide](live.md). The bundle below is a different, build-only target.

Use a disposable Linux environment. You can run the unit tests without a desktop. For the Nix build, use a NixOS builder with `<nixpkgs>` available. The reference build used NixOS 26.11 on ARM64. Choose a matching, trusted Nixpkgs source; the default search path is not a lock file.

```sh
nix-instantiate --eval --strict --json genome/test-policy.nix
nix-instantiate --eval --strict --json -E '(import ./genome/candidate.nix {}).manifest'
nix-build --no-out-link genome/candidate.nix -A bundle
```

The bundle links the NixOS system, `home`, `shell` and `manifest.json`. This does not switch the system, install the shell or produce an ISO. The reference profile uses example labels, has no login account and must not replace a working configuration.

## Desktop integration

Take a snapshot of a disposable NixOS guest. Keep its generated hardware profile, boot configuration, users and recovery path. Review [desktop.nix](../nixos/desktop.nix) before importing it into that guest: it selects Hyprland, greetd, the shell, fonts and lab utilities. Resolve any existing display manager conflict in the guest first. The project has no general-purpose installer.

The development helper expects the SSH alias `nixos-vm` to point only to that guest, rsync on both sides and an active Hyprland login. Check the destination independently. The helper replaces the test user's Hyprland, Kitty, Foot and Quickshell files, reloads the compositor and restarts the shell. It does not install NixOS. The desktop tests drive the pointer and windows; do not run them on a personal desktop or alongside another run.

```sh
ARTEMIS_LAB=nixos-vm scripts/deploy.sh
scripts/shell.sh call glassMode processes
scripts/shell.sh call glassMode simulation
scripts/shell.sh call glassMode memory
python3 -m unittest discover -s tests -v
```

Restore the guest snapshot to undo the experiment. A NixOS rollback alone does not restore home files. Treat all raw recordings and logs as private until reviewed.
