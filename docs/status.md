# Artemis OS · Generation 1

`GENERATION` tracks complete Artemis builds. The small generation number in the original Glass captures is the VM's NixOS system profile, not the Artemis release. The source now labels that counter `NIXOS GEN`.

Artemis OS began as a series of desktop experiments on an ARM64 NixOS virtual machine. This is the first public source snapshot. The earlier design studies, local branches and short commit IDs mentioned in the design plan and genome refer to the private workshop. The public history starts here.

## On the desktop

- The Glass reads local CPU, memory, storage, network, processes and sessions. Its central view switches between a live process scene and a scripted conversation. The script takes one real reading per turn. It calls no AI provider.
- The header and Start use an emulated watch. Search filters the catalogue. Start does not install or launch the listed tools. Application controls on the Glass use the machine's own apps.
- Hyprland provides floating windows and optional tiling. The rail previews, minimizes and restores windows. Press Super+G to see the Glass or return to work, Super+Q for Kitty, Super+V to toggle tiling, Super+F to maximize, Super+N to minimize and Super+Shift+N to restore.
- The lab captures came from NixOS on ARM64 in Parallels. The screenshots mask local identifiers. The public reference configuration uses example filesystem labels and has no preconfigured login or remote access. It builds a lab bundle, not an installer. It has not been boot-tested as a standalone distribution.

## Next experiments

1. Launch installed applications from Start and pin them to the rail. Distinguish a catalogue entry from an installed app.
2. Replace the header's scenario with local readings. Show stale or missing data without calling it zero.
3. Compare two ways of returning to a task: a window preview on the rail and a spatial shortcut on the Glass. Test focus, keyboard access and reduced motion.

## How to evaluate a change

Start with the [design plan](plan.md). The [genome](../genome/README.md) records design choices and their reasons. The [generation workflow](../NEXT.md) tracks a candidate on its own branch. It needs an external coding agent and a disposable Linux lab; there is no background self-updater.

For a new generation, replace the README film, its inline loop and at least three screenshots with the strongest new work. Keep the visual comparison and the reasons for the selection in the generation's design report. Never include private accounts, host identifiers or unreviewed logs.
