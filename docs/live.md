# Artemis OS · Generation 3 live image

[Download the ARM64 image](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-3) · [Source at this tag](https://github.com/manteiga-foundation/artemis-os/tree/generation-3)

This ISO boots a temporary desktop. It is **not a disk installer**, an upgrade or an x86-64 image. Use an ARM64 virtual machine with UEFI, not a Mac's native boot picker. No hard disk or network is required. Changes in the live home, including pins, disappear at shutdown. Do not use the live session for private work: it has no password and does not lock.

## Get the ISO

GitHub limits each release asset to less than 2 GiB. The three parts are pieces of one image, not separate boot disks. The source ZIP does not contain the image.

**Automatic:** Download [get-live.py](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-3/get-live.py) to an empty folder on a local filesystem with at least 5 GB free. Review the [script](https://github.com/manteiga-foundation/artemis-os/blob/generation-3/scripts/get-live.py), then run this command there with Python 3.9 or newer:

```sh
python3 get-live.py
```

The script downloads the parts in order and checks the full SHA-256 before creating `artemis-os-g3-live-aarch64.iso`. It does not overwrite an existing image. On Windows, use `py -3 get-live.py`. If you downloaded the parts yourself, use `python3 get-live.py --offline` in the same directory.

**Manual:** Download [part A](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-3/artemis-os-g3-live-aarch64.iso.part-a), [part B](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-3/artemis-os-g3-live-aarch64.iso.part-b), [part C](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-3/artemis-os-g3-live-aarch64.iso.part-c) and [SHA256SUMS](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-3/SHA256SUMS). Allow 10 GB free. In a new directory on macOS or Linux:

```sh
cat artemis-os-g3-live-aarch64.iso.part-a artemis-os-g3-live-aarch64.iso.part-b artemis-os-g3-live-aarch64.iso.part-c > artemis-os-g3-live-aarch64.iso
shasum -a 256 -c SHA256SUMS
```

On Linux, `sha256sum -c SHA256SUMS` is equivalent. All four lines must report `OK`. Do not boot an image with a digest mismatch.

| Image | Value |
| --- | --- |
| File | `artemis-os-g3-live-aarch64.iso` |
| Size | 4,680,292,352 bytes (4.36 GiB) |
| SHA-256 | `6df9db919bf58d263469a2ba1689b81f9fde2ab60d35b1cad22f17add32ef7db` |
| Platform | AArch64, UEFI optical media, NixOS 26.11 |

## Boot and explore

1. Create a disposable ARM64 Linux VM with UEFI, Secure Boot off, a graphical display and keyboard. The image was tested in Parallels Desktop with 4 virtual CPUs, 4 GB of memory, VirtIO graphics, no hard disk and no network. Allow more memory for large applications. Leave shared folders and personal disks disconnected.
2. Attach the **assembled ISO** as the virtual CD/DVD. Boot from that drive and select the default Artemis entry. Keep the ISO attached. Use the graphical console, not the serial login. Software emulation can take several minutes, including a black screen while graphics start.
3. The `live` user starts automatically, without an administrator password or SSH server. Press **Super+G** for the desktop, **Super+A** for Local Apps, **Super+W** for the watch, **Super+E** for Files or **Super+Q** for Kitty. Super is the Windows key, or the Command key when a Mac VM forwards it. **Ctrl+P** pins an application in Local Apps.
4. Use **Shut Down** and confirm to end the session. Detach the ISO when finished.

![The desktop after booting the image with no disk and no network: open windows around the core.](../generations/3/live-desktop.png)

To check the launcher, press Super+A, type `calc` and press Enter. [Calculator should open](../generations/3/live-calculator.png).

**Expected in the live session.** Super+L answers with a notice instead of locking, because there is no password to open it again. A display at least 2,400 pixels wide is drawn at a scale of 1.6; a smaller one pixel for pixel. Under software emulation animation can be slow and readings may show as old.

Network services, meetings, remote accounts, container engines and virtualization backends are not set up by the image. The estate rehearsal and the dialogue under AI Simulation are simulations.

## Build from reviewed source

Use a clean `aarch64-linux` NixOS builder. The public profile imports `nixos/desktop.nix`, not the lab's disk configuration or a running user profile. Do not run `nixos-rebuild switch` with the live profile.

```sh
git clone --branch generation-3 --depth 1 https://github.com/manteiga-foundation/artemis-os.git
cd artemis-os
pin=$(mktemp -d)
curl -fL https://releases.nixos.org/nixos/26.11/nixos-26.11.3221.1fbe61b5b277/nixexprs.tar.xz -o "$pin/input.tar.xz"
printf '%s  %s\n' 5ee57b72b7c5e67542625664dbe9070917192a8cd363c95e3fa37df7da7e617a "$pin/input.tar.xz" | sha256sum -c - || exit 1
mkdir "$pin/tree"
tar -xJf "$pin/input.tar.xz" --strip-components=1 -C "$pin/tree"
export NIX_PATH="nixpkgs=$pin/tree"
nix-instantiate --eval --strict --json tests/iso.nix
nix-build '<nixpkgs/nixos>' -I nixos-config="$PWD/nixos/live.nix" -A config.system.build.isoImage --cores 3 --max-jobs 2 -o image
sha256sum image/iso/*.iso
```

The checksum above identifies the published binary, not a guarantee of bit-identical independent builds. [Verification](../generations/3/verification.md) records the build and the boot. [Notices](../nixos/live-notices.txt) identify the package sources and licenses.
