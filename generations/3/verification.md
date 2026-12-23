# Verification of Generation 3

**Product.** Commit `a285e72` holds the last change to `nixos/`, `home/` and `shell/`. Later commits carry checks, pictures and documents.

**Input.** NixOS 26.11.3221, revision `1fbe61b5b2777efca71359c92e61e1a638760997`, from `nixexprs.tar.xz` with SHA-256 `5ee57b72b7c5e67542625664dbe9070917192a8cd363c95e3fa37df7da7e617a`.

**Target.** An ARM64 Parallels guest: 4 processors, 5 GB, virtio GPU, its own 64 GB disk, a throwaway account. Installed from `tests/guest.nix` with `nixos-install`, then upgraded in place through several system generations.

## Final run

| Check | Result |
| --- | --- |
| Desktop suite on the guest, 2560 x 1600 | 113 of 115 passed in 520.071 s. 1 needs Linux tools and passed there on its own. The front page check waited for the changelog and passed once it was written |
| Model tests | 129 passed |
| Offline checks: shipped files, collector, download helper, generation ledger, front page | Passed |
| Live image profile, `tests/iso.nix` | Passed |

## Boot, sign-in and lock

| Check | Result |
| --- | --- |
| Install on an empty disk, boot, sign in | Passed. First measured boot 8.6 s |
| Wrong, then right password at the greeter | Refused, then signed in |
| Greeter that cannot draw | The text greeter took over |
| Lock: wrong and right password; desktop shell restarted behind it | Stayed locked until the right password |
| Lock process killed, ended by SIGTERM, or unable to load | Hyprlock took over each time |
| Idle lock, with the shipped configuration and the time shortened to 4 s | Locked. The idle daemon let go of its hold on sleep only after the compositor reported the lock |
| Wrong password at the lock | Written to the operator's journal, not the system's. The watch now reads both |
| Administrator request: wrong, right, cancelled, two administrators | Refused, granted, denied, the one at the keyboard asked first |
| Test password in the shell's and the lock's logs | Not found |

## The live image

`artemis-os-g3-live-aarch64.iso`, 4,680,251,392 bytes, SHA-256 `47fdaf0916eece70c30a07d7e11ec07efe373b7e6226f25fab0896f0e12823f9`. Built from the product commit with the commands in the [guide](../../docs/live.md) and published in three parts with the [release](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-3).

Booted in a new Parallels guest with 4 processors and 4 GB, no hard disk, no network and isolation from the host. The desktop was drawn within 22 seconds of power on, with two other guests running. Local Apps found Calculator, and Calculator, Files and the terminal opened. Super+L and Super+M did nothing, as intended.

![The live desktop with no disk and no network.](live-desktop.png)

## Independent review

A separate agent that had not built the candidate read the product at `697f245` against the base, ran the offline checks on its own copy and compared the ledger with the source. It found one blocker, eight serious faults and six minor ones, and listed claims that went further than the code.

| Found | Now |
| --- | --- |
| Window titles drawn as markup: a page could make the rail fetch an address | Plain text in the whole shell, held by a source check. On the guest the old shell made two requests, the new one none |
| Sleep did not wait for the lock | It does |
| Updated notices never showed their new words | They do |
| "The firewall is off" on machines that use nftables | Any of its usual services counts |
| Refusals at the lock were not counted | They are |
| A program could blind the machine view with line breaks in its name | One record a process, whatever its name |
| Every account could capture traffic with Sniffnet | Only those named in `artemis.operators` |
| The greeter and the session assumed a US keyboard | Both follow the machine's configuration |
| With two administrators, the second was asked for the first one's password | The one at the keyboard is asked; Tab changes account |
| Six minor faults: critical notices pushed out of a full list, a lock claim left behind by a crash, sign out in the live image, one shell a machine, two settings that could not be overridden, Nmap's licence | Five fixed, the licence stated |
| Claims in the ledger | Corrected |

The reviewer is a language model of the same family as the builder. It is not a security audit, and no person outside the project has reviewed this release.

## Cost

See [baseline](baseline.md): both generations on the same guest with the same windows. The figures were taken at `3c128ec`, before the last fixes.

## Found on the way

- A window entered from the desktop, the rail or by restoring it stayed under the ones that covered it. Found while filming.
- During a recording the compositor sends about 400 events a second, and the shell waited for quiet before reading the windows again. New windows were missing until then.
- A machine with no open port read as "Doors did not answer", and a silent service manager as nothing failed.
- An application added to a new home did not appear before the shell was restarted.
- nwg-look had no title bar. Seen on the maintainer's own machine.

## Not checked

A real suspend and resume, real brightness and media keys, more than one display, encrypted disks at the splash, a keyboard other than US at the greeter, screen readers, x86-64, and an upgrade that is interrupted.
