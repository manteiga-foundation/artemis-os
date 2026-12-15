#!/usr/bin/env python3
"""The header at the scenario's three moments, captured from the running shell on the VM.

    scripts/header-shots.py            # writes docs/header/moments.png

Each strip is the real header at the VM's own pixels (needs Pillow on the Mac).
"""
import json, os, subprocess
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "header", "moments.png")
TMP = os.path.join(os.environ.get("TMPDIR", "/tmp"), "artemis-header-shots")
VM = "nixos-vm"
MOMENTS = [("CALM  09:12", "calm"), ("DEVELOPING  10:21", "developing"), ("CONTAINING  10:58", "containing")]
SESSION = ('export XDG_RUNTIME_DIR=/run/user/$(id -u); export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E "^wayland-[0-9]+$" | head -1); '
           'export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-); ')


def capture():
    os.makedirs(TMP, exist_ok=True)
    lines = [SESSION,
             'c() { quickshell ipc -c artemis call artemis "$@" > /dev/null; }',
             # The pointer is drawn into screenshots and the maintainer's own pointer moves it:
             # park it below the strip, and retake a shot it wandered into.
             'park() { hyprctl dispatch "hl.dsp.cursor.move({x=900, y=700})" > /dev/null; }',
             'clear_of_strip() { y=$(hyprctl cursorpos | sed -E "s/.*, *//"); [ "${y%.*}" -gt 90 ]; }',
             "w=$(hyprctl monitors -j | tr -d ' \\n' | sed -E 's/.*\"width\":([0-9]+).*\"scale\":([0-9.]+).*/\\1 \\2/' | awk '{printf \"%d\", $1 / $2}')",
             'mkdir -p /tmp/header-shots; c width 0']
    for i, (_, name) in enumerate(MOMENTS):
        lines.append(f"c moment {name}; sleep 1.4")
        lines.append(f'for try in 1 2 3 4 5 6; do park; sleep 0.15; grim -g "0,0 ${{w}}x58" /tmp/header-shots/{i}.png; clear_of_strip && break; done')
    lines.append("c play 1")
    subprocess.run(["ssh", VM, "bash -s"], input="\n".join(lines), text=True, check=True)
    subprocess.run(["rsync", "-a", f"{VM}:/tmp/header-shots/", TMP + "/"], check=True)


def font(size, bold=False):
    path = os.path.join(ROOT, "shell/fonts/titillium-web-latin-%s-normal.woff" % ("700" if bold else "400"))
    return ImageFont.truetype(path, size)


def compose():
    BG, INK, DIM, LINE = (2, 6, 26), (238, 243, 255), (169, 189, 247), (76, 111, 224)
    strips = [(cap, Image.open(f"{TMP}/{i}.png").convert("RGB")) for i, (cap, _) in enumerate(MOMENTS)]
    sw, sh = strips[0][1].size
    M, CAP, GAP, HEAD = 70, 46, 34, 130
    sheet = Image.new("RGB", (sw + 2 * M, HEAD + len(strips) * (CAP + sh + GAP) + M - GAP), BG)
    d = ImageDraw.Draw(sheet)
    d.text((M, 46), "THE HEADER AT THREE MOMENTS OF THE EMULATED MORNING", font=font(34, True), fill=INK)
    d.line((M, 104, M + sw, 104), fill=LINE, width=2)
    y = HEAD
    for cap, im in strips:
        d.text((M, y + 6), cap, font=font(26), fill=DIM)
        sheet.paste(im, (M, y + CAP))
        y += CAP + sh + GAP
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    sheet.save(OUT)


if __name__ == "__main__":
    capture()
    compose()
    print(OUT)
