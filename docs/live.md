# Artemis OS · Generation 2 live preview

[Download the ARM64 preview](https://github.com/manteiga-foundation/artemis-os/releases/tag/generation-2-live) · [Source at this tag](https://github.com/manteiga-foundation/artemis-os/tree/generation-2-live)

This ISO boots a temporary desktop. It is **not a disk installer**, an upgrade or an x86-64 image. Use an ARM64 virtual machine with UEFI, not a Mac's native boot picker. No hard disk or network is required. Changes in the live home, including pins, disappear on reboot. Do not use the live session for private work.

## Get the ISO

GitHub limits each release asset to less than 2 GiB. The two parts are pieces of one image, not separate boot disks. The source ZIP does not contain the image.

**Automatic:** Download [get-live.py](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-2-live/get-live.py) to an empty folder on a local filesystem with at least 5 GB free. Review the [script](https://github.com/manteiga-foundation/artemis-os/blob/generation-2-live/scripts/get-live.py), then run this command there with Python 3.9 or newer:

```sh
python3 get-live.py
```

The script downloads the parts in order and checks the full SHA-256 before creating `artemis-os-g2-live-aarch64.iso`. It does not overwrite an existing image. On Windows, use `py -3 get-live.py`. If you downloaded both parts yourself, use `python3 get-live.py --offline` in the same directory.

**Manual:** Download [part A](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-2-live/artemis-os-g2-live-aarch64.iso.part-a), [part B](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-2-live/artemis-os-g2-live-aarch64.iso.part-b) and [SHA256SUMS](https://github.com/manteiga-foundation/artemis-os/releases/download/generation-2-live/SHA256SUMS). Allow 9 GB free. In a new directory on macOS or Linux:

```sh
cat artemis-os-g2-live-aarch64.iso.part-a artemis-os-g2-live-aarch64.iso.part-b > artemis-os-g2-live-aarch64.iso
shasum -a 256 -c SHA256SUMS
```

On Linux, `sha256sum -c SHA256SUMS` is equivalent. All three lines must report `OK`. Do not boot an image with a digest mismatch.

| Image | Value |
| --- | --- |
| File | `artemis-os-g2-live-aarch64.iso` |
| Size | 4,117,635,072 bytes (3.83 GiB) |
| SHA-256 | `971ea650e9357959887ebf09d9e33ff832f90ca6144cd3895f8f8e6dad002741` |
| Platform | AArch64, UEFI optical media, NixOS 26.11 |

## Boot and explore

1. Create a disposable ARM64 Linux VM with UEFI, Secure Boot off, a graphical display and keyboard. The test configuration uses 3 virtual CPUs, 4 GiB RAM, VirtIO graphics at 1440 × 900 and a SCSI CD-ROM. Allow more memory for large applications. Leave shared folders and personal disks disconnected.
2. Attach the **assembled ISO** as the virtual CD/DVD. Boot from that drive and select the default Artemis entry. Keep the ISO attached. Use the graphical console, not the serial login. Software emulation can take several minutes, including a black screen while graphics start.
3. The `live` user starts automatically, without an administrator password or SSH server. Press **Super+A** for Local Apps, **Super+E** for Files, **Super+Q** for Kitty or **Super+G** for the Glass. Super is the Windows key or the Command key when forwarded by a Mac VM. Use **Tab** in Start to change search scope and **Ctrl+P** to pin an app.
4. Use **Shut Down** and confirm to end the session. If you sign out to a login prompt, restart the VM to return to the temporary desktop. Detach the ISO when finished.

![Local Apps shows 38 entries on the temporary ARM64 desktop after booting the ISO.](../generations/2/live-apps.png)

To check the launcher, type `calc` and press Enter. [Calculator should open with a button on the rail](../generations/2/live-calculator.png).

**Known display issue:** `/ISO IS 100% FULL` refers to the read-only CD, not the writable temporary home or your computer's disk. Under software emulation, animation can be slow and readings may show `STALE`.

Office and System launch local applications. The estate, Defense and Offense catalogues and AI exchange are simulations. Network services, meetings, remote accounts, container engines and virtualization backends are not provisioned by the image. This preview is not a completed Generation 2 release.

## Build from reviewed source

Use a clean `aarch64-linux` NixOS builder. The public profile imports `nixos/desktop.nix`, not the lab's disk configuration or a running user profile. Do not run `nixos-rebuild switch` with the live profile.

```sh
git clone --branch generation-2-live --depth 1 https://github.com/manteiga-foundation/artemis-os.git
cd artemis-os
pin=$(mktemp -d)
curl -fL https://releases.nixos.org/nixos/26.11/nixos-26.11.2553.58ac2f0e900f/nixexprs.tar.xz -o "$pin/input.tar.xz"
printf '%s  %s\n' 8ade8bbd1606f59166789a6bd2683e3e7f29e729d8e2a51da3c554b47108e1f2 "$pin/input.tar.xz" | sha256sum -c - || exit 1
mkdir "$pin/tree"
tar -xJf "$pin/input.tar.xz" --strip-components=1 -C "$pin/tree"
export NIX_PATH="nixpkgs=$pin/tree"
nix-instantiate --eval --strict --json tests/iso.nix
nix-build '<nixpkgs/nixos>' -I nixos-config="$PWD/nixos/live.nix" -A config.system.build.isoImage --cores 3 --max-jobs 2 -o image
sha256sum image/iso/*.iso
```

The checksum above identifies the published binary, not a guarantee of bit-identical independent builds. [Build evidence](../generations/2/verification.md) distinguishes the ISO from the lab bundle and earlier direct-kernel boot. [Notices](../nixos/live-notices.txt) identify the package sources and licenses.
