# Generation 2 • ARM lab checkpoint

Product revision `521ee5dede7e4f2e7ad175be986913827e8d282f`. The earlier source export below is superseded. The current VM was authorized for isolated work; its active system stayed at profile 7. No change to the operator's desktop. The pinned source and checks are in [baseline](baseline.md) and [builder record](apps.md).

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
