#!/usr/bin/env python3
"""The Glass, captured from the running shell on the VM.

    scripts/glass-shots.py            # writes docs/glass/{glass,wings,details}.png

  glass.png     the desktop as it is now (the README's picture)
  wings.png     the left wing, the hologram and the right wing at the screen's own resolution
  details.png   the pointer on a process, an action armed, the Glass on a 1280 x 800 screen

Everything shown is the VM itself at the moment of the capture. It shows the Glass on a spare,
empty workspace while it works and returns to the one that was active (needs Pillow on the Mac).
"""
import json, os, subprocess
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "glass")
TMP = os.path.join(os.environ.get("TMPDIR", "/tmp"), "artemis-glass-shots")
VM = "nixos-vm"
SESSION = ('export XDG_RUNTIME_DIR=/run/user/$(id -u); export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E "^wayland-[0-9]+$" | head -1); '
           'export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-); ')
SPARE = 9


def capture():
    os.makedirs(TMP, exist_ok=True)
    lines = [SESSION, 'c() { quickshell ipc -c artemis call artemis "$@" > /dev/null; }',
             'at() { hyprctl dispatch "hl.dsp.cursor.move({x=$1, y=$2})" > /dev/null; sleep 0.2; wlrctl pointer move 1 1; sleep 0.7; }',
             # The pointer is drawn into screenshots: park it in the bottom left corner (the bottom
             # right one reveals the command card).
             'park() { hyprctl dispatch "hl.dsp.cursor.move({x=0, y=4000})" > /dev/null; sleep 0.2; wlrctl pointer move -1 1; sleep 0.3; }',
             "was=$(hyprctl activeworkspace | sed -nE '1s/^workspace ([0-9]+) .*/\\1/p')",
             "mkdir -p /tmp/glass-shots; c still true; c glassSize 0 0; c moment calm",
             "hyprctl dispatch 'hl.dsp.focus({workspace = %d})' > /dev/null; park; sleep 7" % SPARE,  # a few snapshots: rates and history
             'c glassMode simulation; c glassMode memory; c still false; sleep 11; c still true; sleep 0.3',
             "grim /tmp/glass-shots/full.png; c glassMode processes; sleep 1; quickshell ipc -c artemis call artemis read > /tmp/glass-shots/read.json",
             "hyprctl monitors -j > /tmp/glass-shots/monitors.json",
             # The pointer on the busiest process.
             "key=$(grep -o '\"callouts\":\\[\"[^\"]*' /tmp/glass-shots/read.json | sed 's/.*\"//')",
             "set -- $(quickshell ipc -c artemis call artemis glassSpot \"$key\"); at $1 $2",
             "grim -g \"$(( $1 - 330 )),$(( $2 - 230 )) 660x400\" /tmp/glass-shots/pointed.png; park",
             # An action that ends the session, pressed once: armed, and under `glassDry` never run.
             "c glassDry true; set -- $(quickshell ipc -c artemis call artemis glassSpot action:restart); at $1 $2; wlrctl pointer click left; sleep 0.5",
             "grim -g \"$(( $1 - 400 )),$(( $2 - 190 )) 660x400\" /tmp/glass-shots/armed.png; park; sleep 4; c glassDry false",
             "c glassMode simulation; c glassSize 1280 800; c width 1280; sleep 1.5; grim -g '0,0 1280x800' /tmp/glass-shots/small.png; c glassSize 0 0; c width 0",
             "c still false; c play 1", "hyprctl dispatch \"hl.dsp.focus({workspace = $was})\" > /dev/null",
             "hyprctl dispatch 'hl.dsp.cursor.move({x=900, y=700})' > /dev/null"]
    subprocess.run(["ssh", VM, "bash -s"], input="\n".join(lines), text=True, check=True)
    subprocess.run(["rsync", "-a", f"{VM}:/tmp/glass-shots/", TMP + "/"], check=True)


def font(size, bold=False):
    return ImageFont.truetype(os.path.join(ROOT, "shell/fonts/titillium-web-latin-%s-normal.woff" % ("700" if bold else "400")), size)


def sheet(name, title, cells, height):
    """cells: (caption, image). Each is scaled to `height` and they stand in one row."""
    BG, INK, DIM, LINE = (2, 6, 26), (238, 243, 255), (169, 189, 247), (76, 111, 224)
    ims = [(cap, im if im.height == height else im.resize((round(im.width * height / im.height), height), Image.Resampling.LANCZOS)) for cap, im in cells]
    M, CAP, GAP, HEAD = 70, 54, 44, 130
    out = Image.new("RGB", (2 * M + sum(im.width for _, im in ims) + GAP * (len(ims) - 1), HEAD + CAP + height + M), BG)
    d = ImageDraw.Draw(out)
    d.text((M, 46), title.upper(), font=font(34, True), fill=INK)
    d.line((M, 104, out.width - M, 104), fill=LINE, width=2)
    x = M
    for cap, im in ims:
        d.text((x, HEAD + 10), cap, font=font(26), fill=DIM)
        out.paste(im, (x, HEAD + CAP))
        d.rectangle((x - 1, HEAD + CAP - 1, x + im.width, HEAD + CAP + im.height), outline=(11, 31, 102))
        x += im.width + GAP
    out.save(os.path.join(OUT, name + ".png"))
    print(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    capture()
    shot = lambda n: Image.open(f"{TMP}/{n}.png").convert("RGB")
    full = shot("full")
    glass = json.load(open(f"{TMP}/read.json"))["glass"]
    k = json.load(open(f"{TMP}/monitors.json"))[0]["scale"]  # device pixels per layout pixel
    full.resize((1960, round(full.height * 1960 / full.width)), Image.Resampling.LANCZOS).save(os.path.join(OUT, "glass.png"))
    print(os.path.join(OUT, "glass.png"))
    x0, y0, x1, y1 = glass["bezel"]
    hx, hy, hw, hh = glass["hologram"]
    cut = lambda a, b, c, d: full.crop((round(max(0, a) * k), round(b * k), round(min(full.width / k, c) * k), round(d * k)))
    sheet("wings", "The Glass: what the machine is doing, the machine itself, what is at hand",
          [("THE LEFT WING", cut(x0, y0, hx - 10, y1)), ("AI SIMULATION  a question about this machine", cut(hx - 10, y0, hx + hw + 10, y1)),
           ("THE RIGHT WING", cut(hx + hw + 10, y0, x1, y1))], full.crop((0, round(y0 * k), 10, round(y1 * k))).height)
    sheet("details", "The Glass: the pointer on a process, an action armed, a 1280 x 800 screen",
          [("POINTER ON A PROCESS  the island holds still and names it", shot("pointed")), ("RESTART PRESSED ONCE  armed for a few seconds", shot("armed")),
           ("1280 x 800", shot("small"))], 640)
