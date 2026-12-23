# Artemis OS changelog

## Generation 3

[Full changelog](generations/3/CHANGELOG.md)

## Generation 2

[Live preview, 16 December 2026](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-2-live) · [Source](https://github.com/manteiga-foundation/artemis-os/tree/generation-2-live) · [Release notes](generations/2/release.md) · [Verification](generations/2/verification.md)

Generation 2 was published as a preview only. Its ledger was never completed and there is no stable `generation-2` tag. The maintainer closed it at the published preview on 22 December 2026; the open work moved to Generation 3.

- Start and Local Apps open installed applications. Super+A searches them; up to four pins stay across restarts.
- An office suite, mail, calendar, messaging, notes, documents and development tools joined the system. Super+E opens Files.
- SYS reads the machine, with its UTC time, and says when a reading is paused or stale. The estate stayed simulated and marked SIM.
- Start offers Lock and confirmed session exits. The speaker and cog in the header open Sound and Settings.
- An ARM64 UEFI live image runs the desktop without a disk. A helper downloads and verifies it.

## Generation 1

[First public snapshot](https://github.com/manteiga-foundation/artemis-os/tree/generation-1) · [Desktop preview](README.md) · [Current status](docs/status.md)

The first public generation establishes the baseline for future comparisons. It is a source preview, not an installable distribution.

### Beauty and visual evolution

**Window focus.** During development, the active window cast a broad blue glow. Two rounds of refinement softened the halo. A fine white edge now draws the eye to the active window while the surrounding workspace stays dark. [See the windows](docs/readme/windows.png)

**Start.** The early menu used blue and gold throughout. Blue, cinnabar, green and steel now distinguish the four groups. A white wordmark holds them together, leaving gold free to call for attention. [See Start](docs/readme/start.png)

**The Glass.** A curved bezel frames the central hologram. Readings and actions sit on opposite wings, leaving the center open for motion. [See the Glass](docs/readme/glass.png) · [Watch it move](docs/readme/artemis.gif)

### Added

- The Glass, a desktop view of local processes, resource use and network activity.
- Hyprland window controls, workspace previews, the rail and a shortcut back to the Glass.
- A Quickshell interface with a scripted dialogue using real machine readings, a simulated watch and the Start catalogue.
- The Artemis Genome, design decisions and a resumable workflow for building the next generation in isolation.
- A NixOS reference build, desktop model tests and GitHub checks.

### Known limitations

Start does not launch the sample catalogue. The dialogue uses no live AI service. No earlier public generation exists for a package or removal comparison.
