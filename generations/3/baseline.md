# Baseline: Generation 2 as published

Generation 2 was published on 16 December 2026 as an ARM64 live preview (tag `generation-2-live`). Its ledger was never completed and `GENERATION` stayed at 1. On 22 December the maintainer called the next release Generation 3. Commit `38f86e7` closes Generation 2 at the published preview; its product files are those of `2666dc3`.

The six commits from `e159628` to `74354f3` were made on a branch named `generation/2` before that decision. Their messages say Generation 2. They belong to Generation 3 and to no published release.

**Measured on the same guest.** Four processors, 5 GB, virtio GPU, 2560 x 1600 at scale 1.6, NixOS 26.11.3221, three Kitty windows. Only the shell was exchanged. Two runs of 15 s each, percent of one core, collector scripts not included.

| | Generation 2 | Generation 3 |
| --- | --- | --- |
| Shell, desktop in view | 16, 13 | 9, 9 |
| Shell, covered by windows | 8, 11 | 0, 0 |
| Hyprland, desktop in view | 4, 3 | 2, 2 |
| Hyprland, covered | 6, 9 | 0, 0 |
| Shell resident memory, MB | 274 to 277 | 279 to 283 |

Zero means under half a percent over the interval, not no work at all.

**Observed before the work.** The desktop suite of Generation 2 passed 67 of 68 checks on the maintainer's machine at 2560 x 1600. The failure was real: the header dropped its only live cell before any sample figure. Nothing served notifications, no polkit agent ran, Lock had no configuration, and GTK applications opened in light themes.
