# Artemis OS · Generation 3

Artemis OS is an experimental NixOS desktop for cyber defense. Press **Super + G** and the windows you have open stand around a luminous core, above one sentence that says what deserves your attention. Press it again to return to your work.

[![Generation: 3](https://img.shields.io/badge/generation-3-294a95?style=flat-square&labelColor=182440)](generations/3/release.md) [![Stage: experimental](https://img.shields.io/badge/stage-experimental-294a95?style=flat-square&labelColor=182440)](docs/status.md) [![Base: NixOS](https://img.shields.io/badge/base-NixOS-1034a6?style=flat-square&labelColor=182440)](nixos/desktop.nix) [![Desktop: Hyprland](https://img.shields.io/badge/desktop-Hyprland-005d50?style=flat-square&labelColor=182440)](home/hypr/) [![Shell: Quickshell](https://img.shields.io/badge/shell-Quickshell-4e4690?style=flat-square&labelColor=182440)](shell/)

**[Download Generation 3 · ARM64 live ISO](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-3)** · [Verify and boot](docs/live.md) · [What changed](generations/3/CHANGELOG.md) · [Test results](generations/3/verification.md)

Try the desktop in an ARM64 UEFI virtual machine without installing it. Press **Super + A** to search every application on it.

![Four open windows step back and stand around a luminous core. Two turns bring another to the front, it opens over the rest, and the watch panel shows this machine's condition.](docs/readme/artemis.gif)

*The return to work · filmed on a disposable guest. The windows and the readings are live; the note in the editor is an example.* [Download MP4](docs/readme/artemis.mp4)

<p align="center"><a href="#the-desktop">Desktop</a> &nbsp; · &nbsp; <a href="#how-artemis-evolves">Generations</a> &nbsp; · &nbsp; <a href="#try-the-project">Quick start</a> &nbsp; · &nbsp; <a href="docs/plan.md">Design plan</a> &nbsp; · &nbsp; <a href="CONTRIBUTING.md">Contribute</a></p>

## The desktop

**01 &nbsp; Your open work**

Press **Super + G**. The last window you used stands in front. Turn the ring with **Super + Left** and **Super + Right** or the wheel; **Super + Return** or a press goes into the one in front. One row below opens your applications.

**Machine**, at the end of the row, opens the detailed view: processor, memory, network, doors, sessions and the live process tree. **AI Simulation** is there too. Its dialogue is simulated: a script that takes one real reading and calls no model.

![Open windows stand around a luminous core, above one sentence and a row of applications.](docs/readme/glass.png)

**02 &nbsp; Windows and the rail**

Each window has one slim bar on its own ground, a hairline edge and a neutral shadow. Applications with a header of their own keep it, with the same three marks. Hover over a window in the rail to preview it.

**Super + E** opens Files, **Super + Q** Kitty, **Super + N** minimizes, **Super + F** maximizes. Applications start in the night palette; a theme you choose yourself takes precedence. On a layout 2,560 pixels wide or more, the bar, title bars and pointer grow by a quarter.

![Files, a text editor, a calculator and a terminal overlap, each with one slim header on a dark ground.](docs/readme/windows.png)

**03 &nbsp; The watch**

The word beside Start is this machine's condition: CALM, WATCH or ALERT. Press it, or **Super + W**, for the reasons, each with its source, its UTC time and a next step. A source that does not answer reads as a gap, never as zero. **Copy handover** puts the same facts on the clipboard. The sample estate is now a rehearsal, entered from that panel.

![The watch panel lists the reasons behind the condition, each with its source and a next step, and the sources that answered.](docs/readme/watch.png)

**04 &nbsp; Start**

Press the mark in the corner. Start lists programs, not plans: Defense, Offense, Office and System. Command-line tools open on a short card that says what they are for before anything runs.

![The Start panel lists eleven defense tools in three sections beside the core.](docs/readme/start.png)

**05 &nbsp; Arrival, interruption and leaving**

The same core stands on the sign-in screen, the desktop and the lock. **Super + L** locks, and so do ten idle minutes and sleep. **Super + B** opens notices, which stay in memory for the session only. A request for administrator access names the action and the account before it asks for a password.

![The sign-in screen: the core with one question, who takes the watch.](docs/readme/arrival.png)

## How Artemis evolves

The desktop began with a design question: how much can a person learn about a machine without leaving their work?

The [Artemis Genome](genome/README.md) keeps the reasons behind each design choice alongside the code. For example, the active window needs to stand out without casting light over the work inside it. A future compositor can solve that problem differently.

Give a coding agent this repository and one instruction:

> **Build the next generation**

The [build guide](NEXT.md) directs the agent to inspect the current system, plan changes and test a candidate in isolation. Each full generation gets a new number, a new film and a new gallery. The [changelog](CHANGELOG.md) records what changed, what was removed and how to upgrade. A maintainer reviews the result before adoption. Small fixes stay in the same generation.

## Try the project

Download [get-live.py](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-3/get-live.py) into an empty folder and run `python3 get-live.py`. It fetches the three parts, joins them and verifies the ISO against its SHA-256 checksum. [Boot the assembled image](docs/live.md) in an ARM64 UEFI VM. This is a temporary desktop, not a disk installer. Your live home disappears at shutdown.

To use it on a NixOS machine you administer, read the [upgrade and rollback notes](generations/3/recovery.md) first.

With Git, Python 3.9 or later and [Bun](https://bun.sh/), you can inspect the genome and run the desktop logic tests without changing your system:

```sh
git clone https://github.com/manteiga-foundation/artemis-os.git
cd artemis-os
python3 genome/genome.py context
bun test tests/model
python3 -m unittest discover -s tests -p 'test_gen*.py'
```

For the Nix build, follow the [lab guide](docs/lab.md). The [current status](docs/status.md) separates live features from prototypes and lists what comes next.

| Explore | Start here |
| --- | --- |
| Open work and the 3D scene | [Work.qml](shell/Work.qml) · [Core.qml](shell/Core.qml) · [Glass.qml](shell/Glass.qml) |
| Machine readings and window state | [Desktop models](shell/world/) · [Tests](tests/model/) |
| Appearance and interaction | [Theme](shell/Theme.js) · [Window controls](home/hypr/windows.lua) · [Pointer](home/cursor/cursor.py) |
| Design decisions and continuity | [Decision history](genome/decisions.json) · [Ontology](genome/ontology.jsonld) |

## Contribute

Which part of the desktop would you change first? [Join the design discussion](https://github.com/manteiga-foundation/artemis-os/issues/1) or read the [contribution guide](CONTRIBUTING.md). For sensitive reports, use [private reporting](SECURITY.md).

## Credits and license

[Manteiga Foundation](https://github.com/manteiga-foundation) · [MIT license](LICENSE). Third-party works retain their own licenses.

- The [Artemis console](https://github.com/manteiga-foundation/artemis) contributed the mark and visual language. The curved bezel adapts the Quantum Ready Labs display.
- [Game-icons.net](https://game-icons.net/) ([CC BY 3.0](https://creativecommons.org/licenses/by/3.0/)) and [Font Awesome Free](https://fontawesome.com/) ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)), via `react-icons`. The [icon script](scripts/icons.py) adapts the outlines for Qt Quick.
- [Titillium Web](shell/fonts/TitilliumWeb-OFL.txt) and [JetBrains Mono](shell/fonts/JetBrainsMono-OFL.txt) via Fontsource, SIL Open Font License. Window controls use hyprbars and Symbols Nerd Font.
- The system installs [Papirus](https://github.com/PapirusDevelopmentTeam/papirus-icon-theme) icons, the [adw-gtk3](https://github.com/lassekongo83/adw-gtk3) theme and the defense tools as packages from Nixpkgs, under their own licenses.
