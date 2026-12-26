#!/usr/bin/env python3
"""Draw the pictures of the boot screen (the WacOS logo's two V shapes and the progress bar).

usage: boot.py <theme folder>
The logo is the chosen "Overlap" mark: front V  M12 28 L34 74 L54 28, back V  M46 28 L66 74 L88 28,
stroke 12 with round caps and joins, in a 90 x 60 box that starts at (5, 21).
"""
import sys
from PIL import Image, ImageDraw

out = sys.argv[1]
S = 4  # drawn four times larger, then reduced, for smooth edges


def vee(points, px_per_unit):
    w, h = round(90 * px_per_unit), round(60 * px_per_unit)
    img = Image.new("L", (w * S, h * S), 0)
    d = ImageDraw.Draw(img)
    pts = [((x - 5) * px_per_unit * S, (y - 21) * px_per_unit * S) for x, y in points]
    width = round(12 * px_per_unit * S)
    d.line(pts, fill=255, width=width, joint="curve")
    for x, y in pts:  # round caps and a round joint
        d.ellipse([x - width / 2, y - width / 2, x + width / 2, y + width / 2], fill=255)
    mask = img.resize((w, h), Image.LANCZOS)
    white = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    white.putalpha(mask)
    return white


def pill(w, h, colour):
    img = Image.new("L", (w * S, h * S), 0)
    ImageDraw.Draw(img).rounded_rectangle([0, 0, w * S - 1, h * S - 1], radius=h * S // 2, fill=255)
    out_img = Image.new("RGBA", (w, h), colour + (0,))
    out_img.putalpha(img.resize((w, h), Image.LANCZOS))
    return out_img


for scale, tag in ((1, ""), (2, "@2")):
    unit = 2.0 * scale  # the logo is 180 x 120 px at normal size
    vee([(12, 28), (34, 74), (54, 28)], unit).save(f"{out}/front{tag}.png")
    vee([(46, 28), (66, 74), (88, 28)], unit).save(f"{out}/back{tag}.png")
    pill(200 * scale, 5 * scale, (0x3A, 0x3A, 0x3C)).save(f"{out}/track{tag}.png")
    pill(200 * scale, 5 * scale, (255, 255, 255)).save(f"{out}/fill{tag}.png")
