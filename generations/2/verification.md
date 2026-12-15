# Generation 2 • offline checkpoint, not boot evidence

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

## Missing

`nix-instantiate --eval --strict --json genome/test-policy.nix` returned 127 (not installed). Use the approved Linux builder with the verified unpacked source in `PIN`, from separate clean exports of the base and candidate:

```sh
nix-instantiate -I nixpkgs="$PIN" --eval --strict --json -E '(import ./genome/candidate.nix {}).manifest'
nix-build -I nixpkgs="$PIN" --no-out-link genome/candidate.nix -A bundle
```

Review and preserve both evaluated manifests, closure hashes and a GC root. No Nix evaluation, boot, full `python3 -m unittest discover -s tests -v`, compositor measurements, portable image, guest rollback, gallery refresh or independent reproduction has passed here. The generation gate is incomplete. Do not run `finish`.
