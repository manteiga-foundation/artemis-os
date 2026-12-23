# Generation 2 • installed guest, 23 December 2026

**Target.** A new ARM64 Parallels guest: 4 processors, 5 GB, virtio GPU, its own 64 GB disk, a throwaway account. Installed from `tests/guest.nix` with `nixos-install`, then upgraded in place through several system generations. Input: NixOS 26.11.3221, revision `1fbe61b5b2777efca71359c92e61e1a638760997`.

| Check | Result |
| --- | --- |
| Desktop suite against the guest, 2560 x 1600 | 99 passed, 423 s |
| Model tests | 126 passed |
| Install, boot from disk, sign in | Passed. First measured boot 8.6 s |
| Wrong, then right password at the greeter | Refused, then signed in |
| Greeter that cannot draw | The text greeter took over |
| Lock: wrong and right password; asked twice; desktop shell restarted behind it | Stayed locked until the right password |
| Lock process killed, ended by SIGTERM, or unable to load | Hyprlock took over each time |
| Administrator request: wrong, right, cancelled | Refused, granted, denied |
| Test password in the shell's and the lock's logs | Not found |
| Rollback to the previous system generation and forward again | The desktop's files followed |
| Windows closing while the desktop pictures them | Shell lost 25 of 25 before the fix, 0 of 30 after |
| Command-line tools | All 15 have an entry and a card, and every program behind them starts. NetExec prints its version but exits 1 |

**Cost** over 15 s at 2560 x 1600, percent of one core for the shell: open work 7, machine view 18, under windows 0. Resident memory 286 to 323 MB. The earlier 22 percent was measured on another machine at another size and is not a matched comparison.

**Found on the way.** `prlctl capture` returns unfinished frames of a moving screen, so pixels are judged from `grim`. Kitty at an opacity of 0.99 or more loses its colour on this virtual GPU; it runs at 0.985. Hyprland draws an inherited cursor theme over the one named, so this one inherits nothing. NixOS 26.11 ships `pkexec` without setuid and it stays that way; `run0` and services ask through polkit.

**Not checked.** Suspend and resume, real brightness and media keys, more than one display, restoring a home from backup, long and translated names, reduced motion on the new surfaces, encrypted disks at the splash, x86-64. No independent review.

---

# Earlier: ARM lab checkpoint

## UEFI live ISO · generation-2-live

The [build and download guide](../../docs/live.md) covers the separate `nixos/live.nix` target. The tagged tree carries the desktop from `521ee5d` plus this profile. `tests/iso.nix` initially failed because the target was absent. On the pinned ARM input it now verifies EFI, temporary filesystems, the live account and desktop services. The system closure contained 1,561 paths and all 25 expected desktop files. The ISO is 4,117,635,072 bytes, SHA-256 `971ea650e9357959887ebf09d9e33ff832f90ca6144cd3895f8f8e6dad002741`. The split assets were reassembled offline, verified and compared byte for byte. The download test also rejects reversed input and existing destinations.

`xorriso` reported volume `ARTEMIS_G2`, UEFI El Torito image `/boot/efi.img` and `EFI/BOOT/BOOTAA64.EFI`. QEMU on ARM Linux booted the **optical image** with fresh AAVMF variables, TCG, `virt` with GICv3, three CPUs, 4 GiB RAM, a VirtIO SCSI CD-ROM, VirtIO GPU, USB keyboard and tablet. No data disk, network, shared directories, direct kernel or injected login. The guest mounted the CD and store, reached the graphical desktop automatically, and Super+A opened Local Apps with 38 entries. Software rendering was slow enough for the reading to go stale. This is a functional smoke check, not a performance result or installation rehearsal.

Typing `calc` and pressing Enter in the [live shelf](live-apps.png) opened [GNOME Calculator](live-calculator.png) with a Hyprland title bar and rail entry. The ISO itself reports as full because it is a read-only volume; this warning is not a RAM or host disk measurement.

## Earlier lab bundle

Product revision `521ee5dede7e4f2e7ad175be986913827e8d282f`. During the isolated build the ARM guest stayed at profile 7. The subsequent operator-requested desktop integration used the guest's existing NixOS configuration and advanced its profile to 8. The ISO build did not switch it. The pinned source and checks are in [baseline](baseline.md) and [builder record](apps.md).

Clean `git archive 521ee5d nixos home shell genome/candidate.nix` evaluated and built on aarch64-linux with the commands below, using `-o bundle --max-jobs 2 --cores 2` instead of `--no-out-link` to keep a GC root. On the builder: `~/spike/generation-2/521ee5d/bundle` → `/nix/store/vli6cdwxaf393gzzlb7iv3aj29jaglng-artemis-lab-candidate`. `nix-store -q --hash` returned `sha256:13b5ffv399mi8cls49dg8v36d0d1x9vkjm4i51frdqc38z84s6m0` for the bundle tree, **not** a closure archive. Parsed `bundle/manifest.json` equals the independent evaluation (the CLI adds a newline).

The [reference](base.json) and [candidate](candidate.json) have 165 and 197 entries. Comparing multiset rows including versions and store paths yields 32 additions and no removed rows. Both use the same pin and stateVersion 26.11. `nix-store -qR` and `nix path-info -S` show 1,148 → 1,566 closure paths (437 in, 19 out); 5,204,566,664 → 12,749,783,488 bytes. The 7,545,216,824-byte increase is closure size, not required download. Current revision: 99 model tests, 1,212 assertions; 16 offline Python tests plus 2 semantic tests; both Qt probes, all 22 shell QML compilations and Lua parsing passed. Nix policy passed on the builder. [Launch scope and limitations](apps.md).

## Direct kernel smoke test

The boot-tested store image is on the ARM builder at `~/spike/generation-2/521ee5d/boot-work/store.img` (12,724,555,776 bytes, SHA-256 `3c8aef21d8dedfff54eb718adbcb41c729bd6ab5d39cb26c355b36115a8a26d8`). It is an EROFS payload for the matching VM runner, not a standalone boot disk. Keep it separate from subsequent build scratch directories. The tests use the matching system export, not a host Nix channel.

Revision `521ee5d` passed in a fresh QEMU guest under TCG. The builder's `~/spike/generation-2/521ee5d/smoke` points to `/nix/store/jpwf6lx69azlnkanyb8ilhk8lwzldys8-nixos-vm`. The serial log recorded successful registration, Multi-User System, active greetd and `ARTEMIS-CHECK kernel Linux 6.18.67 aarch64`. The guest queried its own system hash (`sha256:1k1ypyfy06kzxmih0hrxw106xaamhscng6lsy5jzq03vqlgvcg4v`), reported PASS at 105.976 s and powered down at 114.466 s. The runner exited zero with no `[FAILED]` lines. Times are guest kernel timestamps, not desktop performance measurements.

Build [boot.nix](boot.nix) beside the exported source with `nix-build -I nixpkgs="$PIN" generations/2/boot.nix -o smoke`. In a new working directory with space for image creation, use an empty temporary directory, unset QEMU overrides and run `timeout 540 ./smoke/bin/run-artemis-lab-vm </dev/null >serial.log 2>&1` from the export. Require exit zero, `ARTEMIS-CHECK PASS`, `reboot: Power down` and no `[FAILED]` lines. The test guest has no network device, host store mount, shared directories or operator account. Its shell and home sources are checked under /etc/artemis; this is not a graphical login, EFI installation or persistent upgrade.

The first attempt reached greetd but failed to register Nix paths: `.links` could not be created on the read-only store. A private tmpfs overlay fixed registration and the shutdown unmount. At 52f8cb8 the independent kernel was Linux 6.18.67 aarch64, the service check read the system hash, verified greetd, reported PASS and powered down. The initial smoke marker without a registration check was insufficient.

## Previous source-only checkpoint

Tested source `f9f2d17b8bbab5b541470bc2a564220a9ed638de` on Darwin arm64. Base and input provenance: [baseline.md](baseline.md). No system was activated. The only build handoff is a source archive outside Git, `../artemis-os-public-generation-2-artifacts/artemis-g2-f9f2d17.tar.gz` relative to the worktree root. SHA-256 `a2f15636437a6684f34508ac95de07ff846677964a0e4ee2e58699955bbe9457`. Export command:

```sh
git archive --format=tar.gz --prefix=artemis-g2-f9f2d17/ -o artemis-g2-f9f2d17.tar.gz f9f2d17b8bbab5b541470bc2a564220a9ed638de nixos home shell genome/candidate.nix
```

Extracted and compared each tree with `diff -qr` and candidate.nix with `cmp`: identical. This is not a Nix store closure, image or installer.

## Executed

- `bun test tests/model`: 96 passed, 1,110 assertions, 87 ms reported. This is test runtime, not a desktop speed comparison.
- `python3 -m unittest discover -s tests -p FILE` with `test_generation.py`, `test_showcase.py`, `test_genome.py`, `test_apps.py`: 9, 1, 2, 1 passed. The last first failed on duplicate Kitty bindings. The showcase gate confirms existing media only. Protocol `uv run --no-project --with pyshacl==0.30.1 python -m unittest discover -s genome -v`: 2 passed with RDFLib deprecation warning.
- `uv run --no-project --with PySide6-Essentials==6.12.1 python tests/qt/launcher.py` and `uv run --no-project --with PySide6==6.12.1 python tests/qt/watch.py` passed. Qt reported font alias population; all six bundled fonts loaded. See [launcher](launcher.md), [watch](watch.md), [design](design.md) and [preference restoration](recovery.md). These are fixture runs, not end-to-end launches.
- `luac -p home/hypr/hyprland.lua`, Qt 6.12.1 `qmlcachegen -o TEMP.qmlc FILE` on all 21 shell QML files, Tree-sitter Nix parsing of five expressions and `git diff --check` passed. Syntax checks do not resolve Quickshell, Hyprland or NixOS modules.

## Pinned build commands

`nix-instantiate --eval --strict --json genome/test-policy.nix` was unavailable on Darwin and passed on Linux. With the verified unpacked source in `PIN`, from separate clean exports of the base and candidate:

```sh
nix-instantiate -I nixpkgs="$PIN" --eval --strict --json -E '(import ./genome/candidate.nix {}).manifest'
nix-build -I nixpkgs="$PIN" --no-out-link genome/candidate.nix -A bundle
```

Outstanding: full `python3 -m unittest discover -s tests -v` against a disposable graphical Hyprland login, matched compositor measurements, portable installer, guest rollback, gallery refresh and independent reproduction. The generation gate is incomplete. Do not run `finish`.
