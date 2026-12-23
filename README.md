# Artemis OS · Generation 2 live preview

Artemis OS is an experimental NixOS desktop for cyber defense. Press **Super + G** to reveal the Glass, a live view of your machine beneath your windows. Press it again to return to your work.

[![Stage: preview](https://img.shields.io/badge/stage-preview-294a95?style=flat-square&labelColor=182440)](docs/status.md) [![Base: NixOS](https://img.shields.io/badge/base-NixOS-1034a6?style=flat-square&labelColor=182440)](nixos/desktop.nix) [![Desktop: Hyprland](https://img.shields.io/badge/desktop-Hyprland-005d50?style=flat-square&labelColor=182440)](home/hypr/) [![Shell: Quickshell](https://img.shields.io/badge/shell-Quickshell-4e4690?style=flat-square&labelColor=182440)](shell/)

**[Download Generation 2 · ARM64 live ISO](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-2-live)** · [Verify and boot](docs/live.md) · [Boot test results](generations/2/verification.md)

Try the desktop in an ARM64 UEFI virtual machine without installing it. Press **Super + A** to search 38 local applications. Open **Office** or **System** to launch an app directly.

![A rotating hologram follows a simulated question about memory, then reveals the full desktop.](docs/readme/artemis.gif)

*The Glass in motion · Generation 1 film, 14 seconds. Simulated dialogue, live memory reading.* [Download MP4](docs/readme/artemis.mp4)

<details>
<summary>Play the full-resolution video on GitHub</summary>

https://github.com/user-attachments/assets/e670b1f5-c81a-4d48-92f2-6d6175fb9e99

</details>

<p align="center"><a href="#the-desktop">Desktop</a> &nbsp; · &nbsp; <a href="#how-artemis-evolves">Generations</a> &nbsp; · &nbsp; <a href="#try-the-project">Quick start</a> &nbsp; · &nbsp; <a href="docs/plan.md">Design plan</a> &nbsp; · &nbsp; <a href="CONTRIBUTING.md">Contribute</a></p>

## The desktop

The pictures below show the Generation 2 candidate on a fresh NixOS guest. The film above and the [live ISO](docs/live.md) predate this redesign.

**01 &nbsp; The desktop**

Press **Super + G**. Your open windows step back and stand around the core, the last one used in front. Turn them with **Super + Left** and **Super + Right** or the wheel; **Super + Return** or a press goes back to one. Below them, one sentence says what deserves attention and one row opens your applications.

**Machine**, at the end of the row, opens the detailed view: processor, memory, network, doors, sessions and the live process tree. **AI Simulation** is there too. Its dialogue is scripted, takes one real reading and calls no model.

![Three open windows stand around a luminous core, above one sentence and a row of applications.](docs/readme/glass.png)

**02 &nbsp; Windows and the rail**

Each window has one slim bar on its own ground, a hairline edge and a neutral shadow. Applications with a header of their own keep it, with the same three marks. Hover over a window in the rail to preview it.

**Super + E** opens Files, **Super + Q** Kitty, **Super + N** minimizes, **Super + F** maximizes. Applications start in the night palette; a theme you choose yourself takes precedence. On a layout 2,560 pixels wide or more, the bar, title bars and pointer grow by a quarter.

![Files, a terminal and a text editor overlap, each with a slim header on a dark ground.](docs/readme/windows.png)

**03 &nbsp; Start and the watch**

Press the mark in the corner. On this machine Start lists only what can open: Defense, Offense, Office and System. Command-line tools open on a short card that says what they read before anything runs. **Super + A** searches every local application.

The word beside Start is this machine's condition: CALM, WATCH or ALERT. Press it, or **Super + W**, for the reasons, each with its source, its UTC time and a next step. A source that does not answer reads as a gap, never as zero. **Copy handover** puts the same facts on the clipboard. The sample shift is now a rehearsal, entered from that panel.

**Super + B** opens notices. They stay in memory for the session only. **Super + L** locks. Requests for administrator access name the program's action and the account before they ask for a password.

![The Start panel lists eleven defense tools in three sections beside the core.](docs/readme/start.png)

## How Artemis evolves

The desktop began with a design question: how much can a person learn about a machine without leaving their work?

The [Artemis Genome](genome/README.md) keeps the reasons behind each design choice alongside the code. For example, the active window needs to stand out without casting light over the work inside it. A future compositor can solve that problem differently.

Give a coding agent this repository and one instruction:

> **Build the next generation**

The [build guide](NEXT.md) directs the agent to inspect the current system, plan changes and test a candidate in isolation. Each full generation gets a new number, a new film and a new gallery. The [changelog](CHANGELOG.md) records what changed, what was removed and how to upgrade. A maintainer reviews the result before adoption. Small fixes stay in the same generation.

## Try the project

Download [get-live.py](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-2-live/get-live.py) into an empty folder and run `python3 get-live.py`. It fetches both parts, joins them and verifies the ISO against its SHA-256 checksum. [Boot the assembled image](docs/live.md) in an ARM64 UEFI VM. This is a temporary desktop, not a disk installer. Your live home disappears at shutdown. The AI conversation is scripted and calls no model.

With Git, Python 3.9 or later and [Bun](https://bun.sh/), you can inspect the genome and run the desktop logic tests without changing your system:

```sh
git clone https://github.com/manteiga-foundation/artemis-os.git
cd artemis-os
python3 genome/genome.py context
bun test tests/model
python3 -m unittest discover -s tests -p 'test_gen*.py'
```

For the Nix build, follow the [lab guide](docs/lab.md). The [current status](docs/status.md) separates live features from prototypes and lists the next experiments.

| Explore | Start here |
| --- | --- |
| Curved display and 3D scene | [Glass.qml](shell/Glass.qml) · [Core.qml](shell/Core.qml) · [Exchange.qml](shell/Exchange.qml) |
| Machine readings and window state | [Desktop models](shell/world/) · [Tests](tests/model/) |
| Appearance and interaction | [Theme](shell/Theme.js) · [Window controls](home/hypr/windows.lua) |
| Design decisions and continuity | [Decision history](genome/decisions.json) · [Ontology](genome/ontology.jsonld) |

## Contribute

Which part of the desktop would you change first? [Join the design discussion](https://github.com/manteiga-foundation/artemis-os/issues/1) or read the [contribution guide](CONTRIBUTING.md). For sensitive reports, use [private reporting](SECURITY.md).

## Credits and license

[Manteiga Foundation](https://github.com/manteiga-foundation) · [MIT license](LICENSE). Third-party works retain their own licenses.

- The [Artemis console](https://github.com/manteiga-foundation/artemis) contributed the mark and visual language. The curved bezel adapts the Quantum Ready Labs display.
- [Game-icons.net](https://game-icons.net/) ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)) and [Font Awesome Free](https://fontawesome.com/) ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), via `react-icons`. The [icon script](scripts/icons.py) adapts the outlines for Qt Quick.
- [Titillium Web](shell/fonts/TitilliumWeb-OFL.txt) and [JetBrains Mono](shell/fonts/JetBrainsMono-OFL.txt) via Fontsource, SIL Open Font License. Window controls use hyprbars and Symbols Nerd Font.
