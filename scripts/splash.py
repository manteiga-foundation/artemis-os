#!/usr/bin/env python3
"""Draws the boot splash's pictures (nixos/splash/*.png) from the shell's own font and mark.

    uv run --no-project --with pillow python scripts/splash.py
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'nixos/splash'
FONTS = ROOT / 'shell/fonts'
WHITE, AZURE, MIST, SKY = (255, 255, 255), (76, 111, 224), (169, 189, 247), (123, 152, 240)
S = 2  # drawn at twice the size, then brought down


def lit(size, draw, halo=AZURE, radii=(18, 6)):
    """What `draw` paints, over its own light."""
    face = Image.new('RGBA', size, (*WHITE, 0))
    draw(ImageDraw.Draw(face))
    out = Image.new('RGBA', size, (*halo, 0))
    for radius in radii:
        light = Image.new('RGBA', size, (*halo, 0))
        light.putalpha(face.getchannel('A').filter(ImageFilter.GaussianBlur(radius * S)).point(lambda a: min(255, int(a * 1.25))))
        out = Image.alpha_composite(out, light)
    return Image.alpha_composite(out, face)


def spaced(d, xy, text, font, fill, gap):
    x, y = xy
    for ch in text:
        d.text((x, y), ch, font=font, fill=fill)
        x += d.textlength(ch, font=font) + gap
    return x - gap


def width(text, font, gap):
    d = ImageDraw.Draw(Image.new('L', (1, 1)))
    return sum(d.textlength(c, font=font) for c in text) + gap * (len(text) - 1)


def word():
    bold = ImageFont.truetype(str(FONTS / 'titillium-web-latin-700-normal.woff'), 44 * S)
    thin = ImageFont.truetype(str(FONTS / 'titillium-web-latin-300-normal.woff'), 44 * S)
    gap = 15 * S
    a, b = width('ARTEMIS', bold, gap), width('OS', thin, gap)
    w, h = int(a + b + 24 * S + 160 * S), 170 * S

    def draw(d):
        x = spaced(d, (80 * S, 52 * S), 'ARTEMIS', bold, (*WHITE, 255), gap)
        spaced(d, (x + 24 * S, 52 * S), 'OS', thin, (*WHITE, 255), gap)
    return lit((w, h), draw).resize((w // S, h // S), Image.LANCZOS)


def mark():
    k, pad = 2.6 * S, 34 * S
    size = int(32 * k + 2 * pad)
    p = lambda *xy: [(pad + x * k, pad + y * k) for x, y in xy]

    def draw(d):
        d.line(p((16, 2), (28, 9), (28, 23), (16, 30), (4, 23), (4, 9), (16, 2)), fill=(*WHITE, 255), width=int(1.6 * k), joint='curve')
        for a, b in (((16, 2), (16, 16)), ((16, 16), (28, 9)), ((16, 16), (4, 9)), ((16, 16), (16, 30))):
            d.line(p(a, b), fill=(*WHITE, 150), width=int(0.9 * k))
        d.ellipse(p((13, 13), (19, 19)), fill=(*WHITE, 255))
    return lit((size, size), draw).resize((size // S, size // S), Image.LANCZOS)


def small(text, colour):
    font = ImageFont.truetype(str(FONTS / 'jetbrains-mono-latin-500-normal.woff'), 13 * S)
    gap = 4 * S
    w, h = int(width(text, font, gap)) + 8 * S, 26 * S
    im = Image.new('RGBA', (w, h), (*colour, 0))
    spaced(ImageDraw.Draw(im), (4 * S, 3 * S), text, font, (*colour, 255), gap)
    return im.resize((w // S, h // S), Image.LANCZOS)


if __name__ == '__main__':
    OUT.mkdir(exist_ok=True)
    pictures = {'word': word(), 'mark': mark(), 'line': small('CYBER DEFENSE', MIST),
                'ask': small('THIS DISK IS LOCKED', MIST), 'track': Image.new('RGBA', (1, 1), (*AZURE, 110)),
                'light': Image.new('RGBA', (1, 2), (*WHITE, 255)), 'dot': Image.new('RGBA', (7, 7), (*WHITE, 255)),
                'field': Image.new('RGBA', (320, 40), (7, 20, 65, 235))}
    for name, picture in pictures.items():
        picture.save(OUT / (name + '.png'), optimize=True)
        print(name, picture.size)
