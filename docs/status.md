# Artemis OS · Generation 2 live preview

The default branch contains the [Generation 2 live preview](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-2-live). The ARM64 ISO booted in a diskless UEFI VM, listed 38 applications and opened Calculator. See the [download guide](live.md), [boot evidence](../generations/2/verification.md) and [remaining work](../generations/2/plan.json). This preview is not a disk installer or a stable release. The reference gallery below shows the [Generation 1 baseline](../generations/2/baseline.md).

`GENERATION` tracks complete Artemis builds. The small generation number in the original Glass captures is the VM's NixOS system profile, not the Artemis release. The source now labels that counter `NIXOS GEN`.

Artemis OS began as a series of desktop experiments on an ARM64 NixOS virtual machine. The earlier design studies, local branches and short commit IDs mentioned in the design plan and genome refer to the private workshop. Public history starts with Generation 1.

## Generation 2 candidate, 23 December 2026

Built on NixOS 26.11.3221, installed on an empty disk in a disposable ARM64 guest and applied to the operator's own virtual machine. It is not a release: `GENERATION` is still 1 and nothing has been published.

- **Redesigned at the operator's request:** window bars, shadow, desktop, top bar and pointer. See the [reasons](../generations/2/design.md).
- **Reads this machine:** the condition, its reasons and the handover. The estate is a rehearsal.
- **New:** open work on the desktop, notices, administrator requests, volume and brightness level, boot splash, graphical greeter with a text fallback, lock with Hyprlock behind it, night palette for GTK and Qt, fifteen command-line tools with cards, Wireshark and Sniffnet.
- **Checked:** see [verification](../generations/2/verification.md) for results and limits.
- **Open:** a new film, a matching live ISO, restoring a home from backup, long and translated names, reduced motion on the new surfaces and an independent review.

## Generation 1 reference desktop

- The Glass reads local CPU, memory, storage, network, processes and sessions. Its central view switches between a live process scene and a scripted conversation. The script takes one real reading per turn. It calls no AI provider.
- The header and Start use an emulated watch. Search filters the catalogue. Start does not install or launch the listed tools. Application controls on the Glass use the machine's own apps.
- Hyprland provides floating windows and optional tiling. The rail previews, minimizes and restores windows. Press Super+G to see the Glass or return to work, Super+Q for Kitty, Super+V to toggle tiling, Super+F to maximize, Super+N to minimize and Super+Shift+N to restore.
- The lab captures came from NixOS on ARM64 in Parallels. The screenshots mask local identifiers. The public reference configuration uses example filesystem labels and has no preconfigured login or remote access. It builds a lab bundle, not an installer. It has not been boot-tested as a standalone distribution.

## Reading the interface

- [The Glass](readme/glass.png) and [its three panels](glass/wings.png): the white edge marks the selected view and topic. The moving diamond shows the current step of the [scripted exchange](glass/exchange.mp4). The mesh dims on smaller screens so the overlapping lines stay distinct.
- [Interaction details](glass/details.png): point at a process to hold its label in place. On the Glass, pressing Sign Out, Restart or Shut Down once displays **PRESS AGAIN**. A second press confirms the action. The last capture shows the desktop at 1280 × 800.
- [Start](start/groups.png): the selected group has a lit icon. The vertical ARTEMIS OS lettering stays white, with each shadow layer at 52% opacity. A square marks an open tool in the scenario. The key below the list gives way to tool descriptions on hover or instructions during search.
- [Clock](start/clock.png): hover over the UTC time to see the same moment in the machine's time zone.

## Candidate work

The [ARM checkpoint](../generations/2/verification.md) passed direct boot, Nix registration, greeter service and poweroff. All 25 grouped application routes mapped matching windows in one private Wayland session. [Launch checks](../generations/2/apps.md) include a pinned Calculator across shell restart and an offline note reopened from Files. These are not a graphical Hyprland boot or an upgrade rehearsal.

Start uses Hyprlock and separately confirmed session exits. The isolated desktop test records requests in dry mode, never ending the builder's session. The desktop declares system-wide document defaults rather than writing a user's preferences.

The header speaker and cog use the same Sound and Settings entries as Start. If an entry is missing, the System group explains why. The private shell check is `TEST_DESKTOP=1 bash tests/wayland/run.sh BUNDLE PIN`; omit the variable for the grouped launcher suite.

[Office and System](../generations/2/apps.md) now open registered applications from Start. The Glass keeps eight shortcuts and a link to all entries. Unavailable firewall state reads UNKNOWN rather than OFF. The [window record](../generations/2/windows.json) covers isolated Wayland launches, not service connectivity.

The [builder record](../generations/2/apps.md) describes the original baseline. A separately requested desktop update subsequently integrated the desktop module and shell on the existing guest. The live ISO was built from the public source with a separate temporary account. It neither copies nor activates the builder profile.

[Verification](../generations/2/verification.md) separates the ARM system build, direct kernel boot and private Wayland launcher checks. [Resume](../generations/2/handoff.md) on this branch. The current builder's desktop is not a test target.

The [candidate package selection](../generations/2/release.md) pairs Files on Super+E with Text Editor. Super+Q remains the terminal. Calendar now declares its local data service. The existing media and brightness shortcuts have command providers; hardware behavior still needs checking.

Numbered pins work by keyboard in Local Apps. The [restore check](../generations/2/recovery.md) covers only the local pin file. The disposable guest is still required for full recovery.

Compare the [three editor lookups](../generations/2/design.md). These are interactive Qt studies on a still backdrop, not a new desktop gallery. The local shelf contracts as results narrow.

[Local readings](../generations/2/watch.md) feed SYS and timestamp each simulated answer. The estate, proposals and shift clock remain simulated. Coverage pauses collection; stale readings do not start a turn.

The [local launcher](../generations/2/launcher.md) separates desktop entries from the sample shift. `ARTEMIS_REDUCED_MOTION=1` at shell startup skips Start's unfolding and neon strike. The rail prioritizes existing window labels over shortcuts.

## Generation 1 experiments

1. Launch installed applications from Start and pin them to the rail. Distinguish a catalogue entry from an installed app.
2. Replace the header's scenario with local readings. Show stale or missing data without calling it zero.
3. Compare two ways of returning to a task: a window preview on the rail and a spatial shortcut on the Glass. Test focus, keyboard access and reduced motion.

## How to evaluate a change

Generation 1 is the [public baseline](../CHANGELOG.md). Each successor opens its changelog with the aesthetic improvements: what changed, why it looks better and where to compare the views. The report also groups delivered changes with evidence, compares two evaluated package manifests and includes a Git inventory. `next.py finish` writes the report and updates the index before stamping the candidate. The [build guide](../NEXT.md) describes the inputs and review steps.

Start with the [design plan](plan.md). The [genome](../genome/README.md) records design choices and their reasons. The [generation workflow](../NEXT.md) tracks a candidate on its own branch. It needs an external coding agent and a disposable Linux lab; there is no background self-updater.

For a new generation, replace the README film, its inline loop and at least three screenshots with the strongest new work. Keep the visual comparison and the reasons for the selection in the generation's design report. Never include private accounts, host identifiers or unreviewed logs.
