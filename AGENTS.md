# Working on Artemis OS

The contract for anyone, person or agent, who changes this repository.

## Build the next generation

When the operator says “Build the next generation” (or its equivalent in another language),
read `NEXT.md` first and run `python3 genome/next.py start` from the repository root. This is
an implementation mandate for an isolated release candidate, not a request for advice or a
model questionnaire. Follow the returned workspace and resume its ledger across sessions.
For this task the isolation rules in `NEXT.md` take precedence over the usual live deployment
loop below. Never deploy to the operator's desktop, publish or ratify a release by implication.

## What it is

A Linux desktop for cyber defense that wears the Artemis console's visual language end to end:
boot, login, compositor, shell, applications. The operator looks after an estate together with
Artemis, the integrated AI, and the desktop is the instrument. The palette and frame language
come from the Artemis console (manteiga-foundation/artemis, `src/views.ts`); this repository
never redefines them, it carries them.

It is designed interface first, as the console was: every surface is drawn on one emulated world
(`shell/world/`) and driven to a finished state, and the functions attach later to shapes that
already exist. The work is divided into parts (`docs/plan.md`), one at a time.

## The loop

1. RED first, run and seen failing for the right reason: a model test in `tests/model/` for the
   emulated world, or a check in `tests/` against the running desktop (hyprctl, files, a virtual
   pointer and keyboard, pixels from a screenshot).
2. GREEN with the smallest change. Only on a verified disposable VM, use the desktop-only
   helper documented in `docs/lab.md`. Do not replace a machine's NixOS configuration.
3. Gates: `bun test tests/model` and `python3 -m unittest discover -s tests -v` pass.
4. Look at it: `scripts/shot.sh`, then confirm what you see with a measurement (pixel values,
   hyprctl output, the shell's own geometry) before changing anything on a visual impression alone.
5. Document: README when what users see changes, `docs/status.md` always; one commit per slice.
   Never push unless the maintainer asks.

## Standing decisions

- NixOS, Hyprland (Lua configuration), the shell in Quickshell (QML).
- The console's palette and fonts: Titillium Web and JetBrains Mono in the shell, Fira Code in
  the terminal. Icons: Game-icons, Font Awesome where it has none; credits in the README.
- Square corners: the console's frames are chamfered, never rounded.
- Gold is kept for what needs the operator, red for a confirmed incident, purple for Artemis.
- A surface draws what the emulated world holds and decides nothing itself. The world is
  deterministic: the same minute of its scenario gives the same screen.
- Uncertain visual choices are rendered as candidates in context and the maintainer picks.
  Candidates stay on a branch of their own; main carries only what was picked.
- What is built, the commands and the file map live in the README and `docs/status.md`, which
  change with every slice; this file holds what changes rarely.
- Formal, concise text; no emojis. MIT licence.
