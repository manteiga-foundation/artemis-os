#!/usr/bin/env python3
"""Draws the Artemis cursors: a folded, angular arrow in the console's white and mist, and the shapes
that go with it. Built by nixos/cursor.nix.

    python3 cursor.py <theme directory>      needs xcursorgen on the path
    python3 cursor.py --sheet <png>          every shape on night and on white, to look at
"""
import math
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw

SIZES = (24, 32, 36, 48, 51, 58, 64, 72, 96)
WHITE, MIST, AZURE, NIGHT = (255, 255, 255, 255), (169, 189, 247, 255), (76, 111, 224, 255), (2, 6, 26, 255)
BOX, OVER = 32, 6  # shapes are drawn in a box of 32 units, at six times the size asked for
EDGE = 1.5         # the night line round every shape: it holds on a white page
ARROW = [(3, 2), (24.5, 13.4), (23.8, 15), (14.6, 17), (11, 26), (9.3, 26.2)]
FOLD = [(3, 2), (14.6, 17), (11, 26), (9.3, 26.2)]


class Pen:
    def __init__(self, size):
        self.k = size * OVER / BOX
        self.image = Image.new('RGBA', (size * OVER, size * OVER), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.image)

    def at(self, points):
        return [(x * self.k, y * self.k) for x, y in points]

    def line(self, points, width, fill):
        p, w = self.at(points), width * self.k
        self.d.line(p, fill=fill, width=round(w), joint='curve')
        for x, y in p:
            self.d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=fill)

    def solid(self, points, fill=WHITE):
        self.line(points + points[:1], 2 * EDGE, NIGHT)
        self.d.polygon(self.at(points), fill=fill)

    def stroke(self, lines, width=2, fill=WHITE):
        for points in lines:
            self.line(points, width + 2 * EDGE, NIGHT)
        for points in lines:
            self.line(points, width, fill)


def turned(points, degrees, about=(16, 16)):
    c, s = math.cos(math.radians(degrees)), math.sin(math.radians(degrees))
    return [(about[0] + (x - about[0]) * c - (y - about[1]) * s, about[1] + (x - about[0]) * s + (y - about[1]) * c) for x, y in points]


def diamond(x, y, r):
    return [(x, y - r), (x + r, y), (x, y + r), (x - r, y)]


def arrow(p, step=0):
    p.solid(ARROW)
    p.d.polygon(p.at(FOLD), fill=MIST)


def pointer(p, step=0):  # the same arrow, lit: there is something to press here
    p.solid(ARROW, WHITE)
    p.d.polygon(p.at(FOLD), fill=AZURE)
    p.solid(diamond(24, 24, 4.2))


def text(p, step=0):
    p.stroke([[(16, 6), (16, 26)], [(12, 4), (14.2, 4), (16, 6), (17.8, 4), (20, 4)], [(12, 28), (14.2, 28), (16, 26), (17.8, 28), (20, 28)]], 1.6)


def cross(p, step=0):
    p.stroke([[(16, 3), (16, 12)], [(16, 20), (16, 29)], [(3, 16), (12, 16)], [(20, 16), (29, 16)]], 1.6)
    p.solid(diamond(16, 16, 1.6))


def heads(p, angles, reach=13):
    shaft = [turned([(16, 16), (16, 16 - reach + 4)], a) for a in angles]
    p.stroke(shaft, 2)
    for a in angles:
        p.solid(turned([(16, 16 - reach), (20.4, 16 - reach + 6), (11.6, 16 - reach + 6)], a), WHITE)
    p.stroke([[points[0], points[1]] for points in shaft][:0], 2)
    for points in shaft:
        p.line(points, 2, MIST)


def refused(p, step=0):
    ring = diamond(16, 16, 11)
    p.stroke([ring + ring[:1], [(11, 11), (21, 21)]], 2.4)


def hexagon(x, y, r):
    return [(x + r * math.sin(math.radians(60 * i)), y - r * math.cos(math.radians(60 * i))) for i in range(6)]


def busy_at(p, x, y, r, step):
    ring = hexagon(x, y, r)
    p.stroke([ring + ring[:1]], 2, (76, 111, 224, 255))
    side, share = divmod(step / 2, 1)
    i = int(side) % 6
    a, b, c = ring[i], ring[(i + 1) % 6], ring[(i + 2) % 6]
    mix = lambda u, v, t: (u[0] + (v[0] - u[0]) * t, u[1] + (v[1] - u[1]) * t)
    p.line([mix(a, b, share), b, mix(b, c, share)], 2.2, WHITE)


def wait(p, step=0):
    busy_at(p, 16, 16, 10, step)


def progress(p, step=0):
    arrow(p)
    busy_at(p, 24, 24, 5, step)


# name: (drawing, hot spot, frames, the other names programs ask for)
SHAPES = {
    'default': (arrow, (3, 2), 1, 'left_ptr arrow top_left_arrow context-menu help question_arrow whats_this copy alias dnd-copy dnd-link dnd-none left_ptr_help'),
    'pointer': (pointer, (3, 2), 1, 'hand hand1 hand2 pointing_hand'),
    'text': (text, (16, 16), 1, 'xterm ibeam vertical-text'),
    'crosshair': (cross, (16, 16), 1, 'cross tcross cell plus zoom-in zoom-out'),
    'move': (lambda p, s=0: heads(p, (0, 90, 180, 270)), (16, 16), 1, 'fleur all-scroll size_all grab openhand grabbing closedhand dnd-move'),
    'ns-resize': (lambda p, s=0: heads(p, (0, 180)), (16, 16), 1, 'n-resize s-resize row-resize sb_v_double_arrow size_ver top_side bottom_side v_double_arrow split_v'),
    'ew-resize': (lambda p, s=0: heads(p, (90, 270)), (16, 16), 1, 'e-resize w-resize col-resize sb_h_double_arrow size_hor left_side right_side h_double_arrow split_h'),
    'nwse-resize': (lambda p, s=0: heads(p, (-45, 135)), (16, 16), 1, 'nw-resize se-resize size_fdiag top_left_corner bottom_right_corner'),
    'nesw-resize': (lambda p, s=0: heads(p, (45, 225)), (16, 16), 1, 'ne-resize sw-resize size_bdiag top_right_corner bottom_left_corner'),
    'not-allowed': (refused, (16, 16), 1, 'no-drop forbidden crossed_circle circle'),
    'wait': (wait, (16, 16), 12, 'watch'),
    'progress': (progress, (3, 2), 12, 'left_ptr_watch half-busy'),
}


def drawn(draw, size, step=0):
    pen = Pen(size)
    draw(pen, step)
    return pen.image.resize((size, size), Image.LANCZOS)


def build(root):
    out = root / 'cursors'
    out.mkdir(parents=True)
    # No Inherits: Hyprland loads the inherited theme over this one and draws that.
    (root / 'index.theme').write_text('[Icon Theme]\nName=Artemis\nComment=A folded arrow in white and mist\n')
    with tempfile.TemporaryDirectory() as made:
        for name, (draw, hot, frames, others) in SHAPES.items():
            lines = []
            for size in SIZES:
                for step in range(frames):
                    path = Path(made) / f'{name}-{size}-{step}.png'
                    drawn(draw, size, step).save(path)
                    x, y = (round(v * size / BOX) for v in hot)
                    lines.append(f'{size} {x} {y} {path}' + (' 70' if frames > 1 else ''))
            subprocess.run(['xcursorgen', '-', str(out / name)], input='\n'.join(lines) + '\n', text=True, check=True)
            for other in others.split():
                (out / other).symlink_to(name)


def sheet(path):
    size, pad = 96, 18
    w = len(SHAPES) * (size + pad) + pad
    page = Image.new('RGBA', (w, 2 * (size + 2 * pad) + 90), (11, 18, 32, 255))
    page.paste((255, 255, 255, 255), (0, size + 2 * pad, w, 2 * (size + 2 * pad)))
    for i, (draw, _, frames, _) in enumerate(SHAPES.values()):
        x = pad + i * (size + pad)
        big, true = drawn(draw, size, 3 if frames > 1 else 0), drawn(draw, 51, 3 if frames > 1 else 0)
        for y in (pad, size + 3 * pad):
            page.alpha_composite(big, (x, y))
        page.alpha_composite(true, (x + 22, page.height - 70))
    page.save(path)


if __name__ == '__main__':
    if sys.argv[1] == '--sheet':
        sheet(sys.argv[2])
    else:
        build(Path(sys.argv[1]))
