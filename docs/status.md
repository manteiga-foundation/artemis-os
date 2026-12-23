# Artemis OS · Generation 3

The default branch contains [Generation 3](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-3), for ARM64. It was installed on an empty disk in a disposable guest and booted from its own live image. See the [changelog](../generations/3/CHANGELOG.md), the [test results](../generations/3/verification.md), the [download guide](live.md) and the [upgrade notes](../generations/3/recovery.md). It is an experimental desktop, not an installer or a supported distribution.

`GENERATION` tracks complete Artemis builds. The number after `NIXOS GEN` on the desktop is the machine's own NixOS system profile, not the Artemis release.

Artemis OS began as a series of desktop experiments on an ARM64 NixOS virtual machine. The earlier design studies, local branches and short commit IDs mentioned in the design plan and genome refer to the private workshop. Public history starts with Generation 1. Generation 2 was published as a live preview only; its open work moved here.

## What is live

- **This machine.** The condition, its reasons and the handover come from the kernel, the service manager, the listening sockets, the mounted volumes and a count of the journal. So does the detailed view behind Machine.
- **Windows and applications.** The ring of open work, the rail, Start, Local Apps, notices, administrator requests, volume and brightness level.
- **Arrival.** Boot splash, graphical greeter with a text fallback, and a lock with Hyprlock behind it.
- **Defense and Offense.** Seventeen programs: fifteen on the command line, each with a card, plus Wireshark and Sniffnet.

## What is not

- **The estate.** Cases, detections, exposure and coverage belong to a rehearsal. It starts only when asked, from the watch panel, and is marked SIM.
- **The dialogue.** AI Simulation is scripted. It takes one real reading a turn and calls no provider.
- **More than one machine.** The watch covers the machine it runs on.

## Keys

| Key | Does |
| --- | --- |
| The corner of the screen | Start |
| Super + A | Local Apps |
| Super + G | The desktop, and back to the windows |
| Super + Left, Super + Right, wheel | Turn the ring of open windows, on the desktop |
| Super + Return | Go into the window in front, on the desktop |
| Super + W | The watch |
| Super + B | Notices |
| Super + L | Lock |
| Super + E, Super + Q | Files, Kitty |
| Super + N, Super + Shift + N | Minimize, restore |
| Super + F, Super + V | Maximize, tiling |

## Options

Set these in the NixOS configuration that imports `nixos/desktop.nix`.

| Option | Default | Does |
| --- | --- | --- |
| `artemis.lockWhenIdle` | `true` | Lock after ten idle minutes. Sleep locks either way |
| `artemis.reducedMotion` | `false` | Hold the desktop still |
| `artemis.greeterPatience` | `25` | Seconds before the text greeter takes over |
| `artemis.display` | none | A fixed display size for a virtual machine, such as `2560x1600`. By default the size follows its window |
| `artemis.operators` | none | Accounts that may capture traffic, with Wireshark or Sniffnet |

The keyboard follows `services.xserver.xkb`, at the greeter as in the session.

## Not tested

Suspend and resume, encrypted disks at the splash, more than one display, real brightness and media keys, screen readers and x86-64.

## What comes next

1. A watch that reads more than one machine, with the same rule: a silent source is a gap.
2. An installer, and an upgrade that can be interrupted.
3. Screen readers, a second language and more than one display.
4. A real assistant behind the scripted one, off by default and with nothing sent without consent.

## Earlier material

The [design plan](plan.md) still describes the first desktop in places. Its pictures show Generation 1: the [three panels](glass/wings.png), the [scripted exchange](glass/exchange.mp4), [interaction details](glass/details.png), [Start's groups](start/groups.png) and the [clock](start/clock.png). The [Generation 2 records](../generations/2/verification.md) cover its live preview, launcher and isolated Wayland checks.

## How to evaluate a change

Each generation opens its [changelog](../CHANGELOG.md) with the aesthetic improvements: what changed, why it looks better and where to compare the views. The report also groups delivered changes with evidence, compares two evaluated package manifests and includes a Git inventory. `next.py finish` writes the report and updates the index before stamping the candidate. The [build guide](../NEXT.md) describes the inputs and review steps.

The [genome](../genome/README.md) records design choices and their reasons. The [generation workflow](../NEXT.md) tracks a candidate on its own branch. It needs an external coding agent and a disposable Linux lab; there is no background self-updater.

For a new generation, replace the README film, its inline loop and at least three screenshots with the strongest new work. Keep the visual comparison and the reasons for the selection in the generation's design report. Never include private accounts, host identifiers or unreviewed logs.
