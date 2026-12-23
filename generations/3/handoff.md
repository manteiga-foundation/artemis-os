# Handoff to Generation 4

## First command

```sh
python3 genome/next.py start
```

Run it from a current `main` with the tag `generation-3`. It opens the next worktree. Read the [verification](verification.md) for what is proven and what is not.

## Decisions to keep, or to overturn with evidence

- The desktop's files ship in the system, under `/etc/xdg`. A copy in the home overrides one program at a time. A rollback therefore carries the matching desktop.
- The condition is a word with reasons. A machine alone never goes above ALERT; red belongs to a confirmed incident, which only a rehearsal can show today.
- An empty answer and silence are different. The collector says which tools answered.
- `pkexec` stays without setuid, as NixOS ships it. `run0` and services ask through polkit.
- Start lists what opens. Plans live in the documents.
- Volatility was left out for its licence. MEMORY needs a free program.

## Pitfalls that cost time

- `prlctl capture` returns unfinished frames of a moving screen. Judge pixels from `grim`.
- Kitty at an opacity of 0.99 or more loses its colour on the virtual GPU. It runs at 0.985.
- Hyprland draws an inherited pointer theme over the one named, so this one inherits nothing.
- A recording sends about 400 compositor events a second. Never wait for quiet alone before refreshing.
- A test that looks for a colour should sample it from the screen first. The virtual GPU does not draw the declared value.
- On an installed guest Hyprland reads `/etc/xdg/hypr`. A copy placed in the home after sign-in is not used until the session starts from it. The shell's own copy is.
- Quickshell watches `~/.local/share/applications` only if it exists when the shell starts.

## Open

- Suspend and resume, encrypted disks at the splash, more than one display, real brightness and media keys, screen readers, x86-64.
- An installer, and an upgrade that can be interrupted.
- Intelligence, cases, timelines, sandboxing, memory images and cloud posture have no program.
- The dialogue is scripted. A real assistant needs consent, a visible boundary for what is sent, and a desktop that works without it.
- `docs/plan.md` still describes the first desktop in places.

## Where things are

The live image is attached to the release in three parts. The lab guest is described by `tests/guest.nix`; the desktop suite runs against whatever answers to the SSH alias `nixos-vm`, so point that alias at a disposable machine.
