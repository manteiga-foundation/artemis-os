# Generation 3

Released 23 December 2026 for ARM64. [Changelog](CHANGELOG.md) · [Design](design.md) · [Verification](verification.md) · [Upgrade and rollback](recovery.md)

Generation 3 redraws the desktop around the work you have open, turns the bar into an honest account of this machine, and carries one picture from sign-in to the lock screen.

**If you run the Generation 2 preview, upgrade.** There, a web page could name itself with an image tag and the desktop would fetch that address from outside the browser. It is fixed here.

## A working day with it

**Start.** The mark, then the core and a question: who takes the watch? A wrong password is refused; a greeter that cannot draw gives way to a text one.

**Look.** Your windows stand around the core. One sentence says what deserves attention. The word beside ARTEMIS and CYBER DEFENSE is this machine's condition. Press it, or Super+W, to see each reason with its source, time and next step.

**Work.** Super+Left and Super+Right turn the windows, Super+Return enters one, Super+G comes back. Each window has one slim bar. Applications open in the night palette.

**Investigate.** Start lists programs, not plans: eleven for defense, the watch among them, and seven for authorised testing. Command-line tools show what they are for before anything runs.

**Be interrupted.** Notices stand at the right and leave by themselves. A critical one waits. Requests for administrator rights name the action and the account.

**Hand over.** Copy handover puts the facts on the clipboard, gaps included. Super+L locks.

## What to download

- **Live image**, ARM64 UEFI. It runs from memory, needs no disk and leaves nothing behind. See the [guide](../../docs/live.md).
- **Source.** Import `nixos/desktop.nix` into a NixOS machine you administer. See the [lab guide](../../docs/lab.md) and [upgrade notes](recovery.md).

## Limits

ARM64 only. No installer. The watch covers one machine; the estate is a rehearsal and the dialogue is scripted, with no model behind it. A real suspend and resume, encrypted disks, several displays and screen readers have not been tested. This is an experimental desktop, not a supported distribution.
