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

![Generation 2 running from the live ISO with Local Apps open.](generations/2/live-apps.png)

*Generation 2 booted from the ISO with no hard disk or network attached. [See Calculator launched from Local Apps](generations/2/live-calculator.png). The reference images below show Generation 1.*

**01 &nbsp; The Glass**

CPU, memory and network activity sit on the left. Applications and session controls sit on the right. Switch to **Processes** to explore the live process tree in 3D.

In **AI Simulation**, choose **Memory**, **Processor** or **Uptime**. A white line marks the selected topic. [Watch one complete exchange](docs/glass/exchange.mp4) or [inspect the controls up close](docs/glass/wings.png).

In the candidate, **SIM** marks the sample watch, including its clock. **SYS** uses the Glass collector instead. A dash means no current reading. Reveal the Glass to resume collection. The scripted exchange shows the UTC time of the reading it holds; switching to Processes cancels the turn.

![The curved Glass surrounds a blue hologram with a memory reading, system charts and application controls.](docs/readme/glass.png)

**02 &nbsp; Windows and the rail**

A thin white edge marks the active window. Hover over a window in the rail to preview it without switching tasks.

The candidate assigns **Super + E** to Files and keeps **Super + Q** for Kitty. Both shortcuts previously opened Kitty.

The speaker in the header opens Sound. The cog opens appearance settings. Calendar uses a local data service without requiring an account. Media and brightness keys require a compatible player or backlight device.

The live Start footer offers Restart and Shut Down with confirmation. Escape cancels. The regular lab profile also offers Lock and Sign Out. Files opens plain text in Text Editor and PDFs in Papers unless you have chosen another application.

The [candidate workbench](generations/2/apps.md) adds Firefox, Thunderbird, Calendar, Element, LibreOffice, Joplin, Papers, KeePassXC, Calculator, VSCodium, JupyterLab and system utilities. Meetings opens Jitsi in Firefox rather than using an unsupported Electron runtime. It requires a network connection.

![A terminal floats over the process monitor, with both windows visible on the workspace rail.](docs/readme/windows.png)

**03 &nbsp; Start**

**Generation 2 candidate:** Open **Office** or **System** to launch a local application directly. Missing entries say so. Defense, Offense and the suggested actions are still samples. The gallery below shows Generation 1.

Press **Super + A**, choose **Software**, or select **All** on the Glass to browse every local app. Tab switches between Groups and Local Apps. Search by name or desktop ID, select with Up or Down, then press Enter to launch or Ctrl+P to pin or unpin. Up to four shortcuts appear in Start and, when space allows, beside Glass on the rail. Escape clears the search before closing.

In Local Apps, use **Ctrl+1** through **Ctrl+4** to launch a pin directly. The shelf shrinks as search narrows and clears the query on dismissal. [Compare three approaches](generations/2/design.md). The original view below groups tools by task in a sample shift. The catalogue is not a list of installed tools.

A square marks an open tool in the sample shift. Hover over a tool to see its description below the list. [Compare all four menu groups](docs/start/groups.png).

![The Start panel shows the defense category with search, suggested actions and a sample case.](docs/readme/start.png)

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
