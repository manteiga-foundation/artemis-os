#!/usr/bin/env python3
"""Start's four groups and the header's clock, captured from the running shell on the VM.

    scripts/start-shots.py            # writes docs/start/groups.png and docs/start/clock.png

Each cell is the real desktop at the VM's own pixels (needs Pillow on the Mac).
"""
import os, subprocess
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "start")
TMP = os.path.join(os.environ.get("TMPDIR", "/tmp"), "artemis-start-shots")
VM = "nixos-vm"
SESSION = ('export XDG_RUNTIME_DIR=/run/user/$(id -u); export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E "^wayland-[0-9]+$" | head -1); '
           'export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-); ')
W, H = 828, 680   # header and panel, layout pixels
GROUPS = [("defense", "developing", "DEFENSE"), ("offense", "developing", "OFFENSE  inside an engagement"), ("office", "calm", "OFFICE"), ("system", "calm", "SYSTEM")]


def capture():
    os.makedirs(TMP, exist_ok=True)
    lines = [SESSION, 'c() { quickshell ipc -c artemis call artemis "$@"; }',
             # The pointer is drawn into screenshots: park it away from the panel.
             'park() { hyprctl dispatch "hl.dsp.cursor.move({x=1500, y=1100})" > /dev/null; }',
             'shut() { c read | grep -q \'"startOpen":true\' && c start > /dev/null; sleep 0.5; }',
             'mkdir -p /tmp/start-shots; c width 0']
    for group, moment, _ in GROUPS:
        lines += ["shut; c moment %s > /dev/null; c start > /dev/null; sleep 0.9; c group %s; sleep 0.6" % (moment, group),
                  "park; sleep 0.2; grim -g '0,0 %dx%d' /tmp/start-shots/%s.png" % (W, H, group)]
    # The clock, at rest and with the pointer on it (at its end, clear of the figures).
    lines += ["shut; c moment developing > /dev/null; park; sleep 0.5",
              "z=$(c zones | sed -E 's/.*\"clock\":\\[([0-9]+),([0-9]+)\\].*/\\1 \\2/'); set -- $z; x=$((14 + $1)); w=$2",
              "grim -g \"$((x - 330)),0 $((w + 344))x58\" /tmp/start-shots/clock-utc.png",
              "hyprctl dispatch \"hl.dsp.cursor.move({x=$((x + w + 2)), y=30})\" > /dev/null; sleep 0.2; wlrctl pointer move 1 1; sleep 0.7",
              "grim -g \"$((x - 330)),0 $((w + 344))x58\" /tmp/start-shots/clock-local.png", "park; wlrctl pointer move 1 1; c play 1"]
    subprocess.run(["ssh", VM, "bash -s"], input="\n".join(lines), text=True, check=True)
    subprocess.run(["rsync", "-a", f"{VM}:/tmp/start-shots/", TMP + "/"], check=True)


def font(size, bold=False):
    return ImageFont.truetype(os.path.join(ROOT, "shell/fonts/titillium-web-latin-%s-normal.woff" % ("700" if bold else "400")), size)


def sheet(name, title, cells, columns):
    BG, INK, DIM, LINE = (2, 6, 26), (238, 243, 255), (169, 189, 247), (76, 111, 224)
    ims = [(cap, Image.open(f"{TMP}/{shot}.png").convert("RGB")) for cap, shot in cells]
    cw, ch = max(i.width for _, i in ims), max(i.height for _, i in ims)
    M, CAP, GAP, HEAD = 70, 50, 40, 130
    rows = (len(ims) + columns - 1) // columns
    out = Image.new("RGB", (2 * M + columns * cw + (columns - 1) * GAP, HEAD + rows * (CAP + ch + GAP) + M - GAP), BG)
    d = ImageDraw.Draw(out)
    d.text((M, 46), title.upper(), font=font(34, True), fill=INK)
    d.line((M, 104, out.width - M, 104), fill=LINE, width=2)
    for n, (cap, im) in enumerate(ims):
        x, y = M + (n % columns) * (cw + GAP), HEAD + (n // columns) * (CAP + ch + GAP)
        d.text((x, y + 8), cap, font=font(26), fill=DIM)
        out.paste(im, (x, y + CAP))
    out.save(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    capture()
    sheet("groups", "Start: the four groups", [(cap, group) for group, _, cap in GROUPS], 2)
    sheet("clock", "The clock, at rest and under the pointer",
          [("AT REST  the world's time, UTC", "clock-utc"), ("POINTER ON IT  the same moment in the machine's zone", "clock-local")], 1)
    print(os.path.join(OUT, "groups.png"))
    print(os.path.join(OUT, "clock.png"))
