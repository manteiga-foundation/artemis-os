# Resume Generation 2

**State on 23 December 2026.** The operator approved applying this candidate to the existing machine, which supersedes the restriction in the older note below. That machine runs it as system profile 9 and later. Profiles 1 to 8, a virtual machine snapshot from before the work and a copy of the earlier files remain. Nothing has been pushed or published.

Test on the disposable guest, never on the operator's desktop: the suite moves the pointer and windows. The suite connects to the SSH alias `nixos-vm`, so check the hostname that answers before every run. A shim that redirects the alias must not leak into build scripts; it once sent a build to the wrong machine.

Next, in order: a new film from the guest; a live ISO from this source; restoring a home from backup; long names and reduced motion; independent review. The operator has not yet judged the redesign in use. Do not run `finish` before that.

---

## Older note, 15 December

From the public main checkout run `python3 genome/next.py start`. Use the returned workspace, inspect `git status -sb`, `git log -7 --oneline` and `python3 genome/next.py status`. The plan is deliberately blocked, not finished. Do not start a private-lab generation or a second writer.

The operator authorized the existing ARM VM. It is the builder, not the session under test. Preserve the snapshot and profile 7. Use a dedicated, independently verified SSH configuration and work only in `~/spike/generation-2`. Keep the `pin`, `base-bundle`, `521ee5d/bundle` and smoke roots. See [verification](verification.md) for the pin, build, direct-boot checks and their limits. Run `bash tests/wayland/run.sh ./bundle ../pin` from the isolated export with `tests/wayland`, `tests/drag.py` and `generations/2/windows.json` present. Repeat with `TEST_DESKTOP=1` for the full shell. These fixtures deliberately omit real profiles, network, device access and operator sockets. Keep raw diagnostics private. Do not point deploy or desktop discovery at the active login.

The [live ISO](../../docs/live.md) reached a graphical Hyprland login under UEFI with a virtual GPU. This supersedes the device-free sandbox limitation, not the need for a restorable test disk or independent gates. Keep matched baseline measurements separate from Sway and QEMU smoke results. The earlier reference profile uses example disk labels and must never be switched onto the builder. The operator separately requested a desktop update and publication of the live preview, not stable promotion. Retain both the prior rollback profile and the builder's updated desktop.

The [shelf](design.md) is a recommendation, not an adopted design. Keep the spatial experiment outside the running shell. Recheck real desktop entries, changing layer height under keyboard focus, pin permissions and disk-write failures, collector restart and the older SYS gate's unit assumption. Check GTK defaults, drafts, translated names and long ID clipping. Retain the existing launch fallback and test recovery separately. The software scene renderer left stale window pixels when folding the menu; whole-scene grabs fixed the study, not proof of Wayland rendering. Full captures can be regenerated with compare.py; the committed sheets and film are fixtures, not release media.

Still required: persistent installation, guest gates, recovery rehearsal, fresh showcase and independent review. Exclude read-only optical volumes from disk pressure warnings in a future build. Do not advance GENERATION or issue a stable tag based on the preview.
