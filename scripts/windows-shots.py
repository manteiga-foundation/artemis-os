#!/usr/bin/env python3
"""Windows and the rail, captured from the running desktop on the VM.

    scripts/windows-shots.py          # writes docs/windows/{desktop,rail}.png

  desktop.png   two windows under the header, the rail below them (the README's picture)
  rail.png      a title bar; the rail with the Glass in view, with two windows, with one
                minimised; a window pointed at on the rail, shown live with its controls

It opens two terminals of its own on a spare workspace, closes them after, and returns to the
workspace that was active (needs Pillow on the Mac).
"""
import json, os, subprocess, time
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "windows")
TMP = os.path.join(os.environ.get("TMPDIR", "/tmp"), "artemis-windows-shots")
VM = "nixos-vm"
SESSION = ('export XDG_RUNTIME_DIR=/run/user/$(id -u); export WAYLAND_DISPLAY=$(ls $XDG_RUNTIME_DIR | grep -E "^wayland-[0-9]+$" | head -1); '
           'export HYPRLAND_INSTANCE_SIGNATURE=$(hyprctl instances | head -1 | tr -d : | cut -c10-); ')

OPENED = []  # the addresses of the windows this script opened, to close them after


def vm(cmd):
    return subprocess.run(["ssh", "-o", "BatchMode=yes", VM, SESSION + cmd], capture_output=True, text=True, timeout=60).stdout


def call(*args):
    return vm("quickshell ipc -c artemis call artemis " + " ".join(str(a) for a in args)).strip()


def clients():
    return json.loads(vm("hyprctl clients -j"))


def at(x, y):
    vm("hyprctl dispatch 'hl.dsp.cursor.move({x=%d, y=%d})' > /dev/null; sleep 0.2; wlrctl pointer move 1 1" % (x, y))


def park():
    # The pointer is drawn into screenshots: the bottom left corner (the right one reveals the card).
    vm("hyprctl dispatch 'hl.dsp.cursor.move({x=0, y=4000})' > /dev/null; sleep 0.2; wlrctl pointer move -1 1; sleep 0.4")


def shot(name):
    vm("grim /tmp/artemis-windows-%s.png" % name)
    path = os.path.join(TMP, name + ".png")
    subprocess.run(["scp", "-q", "%s:/tmp/artemis-windows-%s.png" % (VM, name), path], check=True)
    return Image.open(path).convert("RGB"), json.loads(call("read"))["rail"]


def open_window(title, command=""):
    before = {c["address"] for c in clients()}
    vm("hyprctl dispatch 'hl.dsp.exec_cmd(\"kitty --title %s %s\")' > /dev/null" % (title, command))
    for _ in range(25):
        new = [c for c in clients() if c["address"] not in before and c["title"] == title]
        if new:
            OPENED.append(new[0]["address"])
            time.sleep(0.8)
            return new[0]["address"]
        time.sleep(0.3)
    raise SystemExit("the window %s did not open" % title)


def capture():
    os.makedirs(TMP, exist_ok=True)
    was = json.loads(vm("hyprctl activeworkspace -j"))["id"]
    scale = json.loads(vm("hyprctl monitors -j"))[0]["scale"]
    out = {"scale": scale}
    try:
        call("moment", "calm")
        used = {c['workspace'].get('id') for c in clients()}
        spare = next(n for n in range(91, 200) if n not in used)
        vm("hyprctl dispatch 'hl.dsp.focus({workspace = %d})' > /dev/null" % spare)
        park()
        time.sleep(3)
        out["glass"] = shot("glass")
        a = open_window("Processes", "htop")
        b = open_window("Terminal")
        time.sleep(1.5)
        park()
        out["two"] = shot("two")
        out["clients"] = [c for c in clients() if c["address"] in OPENED]
        for _ in range(3):
            at(*(int(n) for n in call("railSpot", "window:" + a).split()))
            time.sleep(1.8)
            out["pointed"] = shot("pointed")
            preview = out["pointed"][1]
            if preview["preview"] == a and preview["picture"]:
                break
        else:
            raise SystemExit("No rail preview. Move the pointer outside the VM and try again.")
        park()
        time.sleep(0.8)
        vm("hyprctl eval 'require(\"windows\").minimize(\"address:%s\")' > /dev/null" % a)
        time.sleep(1.2)
        out["held"] = shot("held")
    finally:
        for address in OPENED:
            vm("hyprctl dispatch 'hl.dsp.window.close({ window = \"address:%s\" })' > /dev/null" % address)
        call("play", 1)
        vm("hyprctl dispatch 'hl.dsp.focus({workspace = %d})' > /dev/null; hyprctl dispatch 'hl.dsp.cursor.move({x=900, y=700})' > /dev/null" % was)
    return out


def font(size, bold=False):
    return ImageFont.truetype(os.path.join(ROOT, "shell/fonts/titillium-web-latin-%s-normal.woff" % ("700" if bold else "400")), size)


def column(name, title, cells):
    """cells: (caption, image), each at the screen's own resolution, one under the other."""
    BG, INK, DIM, LINE = (2, 6, 26), (238, 243, 255), (169, 189, 247), (76, 111, 224)
    M, CAP, GAP, HEAD = 70, 54, 40, 130
    width = max(im.width for _, im in cells)
    out = Image.new("RGB", (2 * M + width, HEAD + sum(CAP + im.height + GAP for _, im in cells) - GAP + M), BG)
    d = ImageDraw.Draw(out)
    d.text((M, 46), title.upper(), font=font(34, True), fill=INK)
    d.line((M, 104, out.width - M, 104), fill=LINE, width=2)
    y = HEAD
    for cap, im in cells:
        d.text((M, y + 10), cap, font=font(26), fill=DIM)
        out.paste(im, (M, y + CAP))
        d.rectangle((M - 1, y + CAP - 1, M + im.width, y + CAP + im.height), outline=(11, 31, 102))
        y += CAP + im.height + GAP
    out.save(os.path.join(OUT, name + ".png"))
    print(os.path.join(OUT, name + ".png"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    got = capture()
    k = got["scale"]
    two, rail = got["two"]
    two.resize((1960, round(two.height * 1960 / two.width)), Image.Resampling.LANCZOS).save(os.path.join(OUT, "desktop.png"))
    print(os.path.join(OUT, "desktop.png"))

    WIDE = 1040  # layout pixels of every cell, about the screen's middle
    mid = two.width / k / 2
    bottom = two.height / k

    def band(state, above):
        """The rail of a state with `above` layout pixels over it."""
        im, r = got[state]
        return im.crop((round((mid - WIDE / 2) * k), round((r["box"][1] - above) * k), round((mid + WIDE / 2) * k), round(bottom * k)))

    # The title bar of the window in use, its whole width if it fits.
    w = max(got["clients"], key=lambda c: -c["focusHistoryID"])
    x0 = w["at"][0] - 4
    bar = two.crop((round(x0 * k), round((w["at"][1] - 48) * k), round(min(x0 + WIDE, w["at"][0] + w["size"][0] + 4) * k), round((w["at"][1] + 35) * k)))
    im, r = got["pointed"]
    column("rail", "Windows: a title bar on each, and the rail they stand on", [
        ("A TITLE BAR  its title; minimise, maximise, close; dragged to move, pressed twice to maximise", bar),
        ("THE GLASS IN VIEW  its key is lit; each workspace's number with its windows after it", band("glass", 14)),
        ("TWO WINDOWS IN VIEW  they carry their titles, the one in use under a lit tube; the others are tiles", band("two", 14)),
        ("POINTED AT  the window itself, live and small, and what can be done to it", band("pointed", r["box"][1] - r["picture"][1] + 60)),
        ("ONE MINIMISED  held apart at the end, in steel, a press from coming back", band("held", 14)),
    ])
