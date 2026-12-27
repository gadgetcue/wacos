#!/usr/bin/env python3
"""Draws the WacOS pointer set and writes it as an Xcursor theme (no outside tools needed).

Original drawings in the macOS manner: a black arrow with a white edge and a soft shadow, white hands with a black
edge, thin resize arrows. Nothing is copied from Apple's files. Sizes 24, 32, 48, 64 and 96, so the pointer stays
sharp at every scale and at the large sizes Accessibility offers.

usage: cursors.py <theme folder>      e.g. rootfs-overlay/usr/share/icons/WacOS
"""
import math
import os
import struct
import sys
from PIL import Image, ImageDraw, ImageFilter

SIZES = (24, 32, 48, 64, 96)
BOX = 32          # design grid; a nominal-size-24 pointer is drawn on a 32 unit canvas
SS = 4            # supersampling


class Pen:
    """Shapes are drawn into a mask in grid units."""
    def __init__(self, px):
        self.k = px * SS / BOX
        self.im = Image.new("L", (px * SS, px * SS), 0)
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts):
        self.d.polygon([(x * self.k, y * self.k) for x, y in pts], fill=255)

    def line(self, pts, w):
        p = [(x * self.k, y * self.k) for x, y in pts]
        self.d.line(p, fill=255, width=max(1, round(w * self.k)), joint="curve")
        r = w * self.k / 2
        for x, y in p:
            self.d.ellipse((x - r, y - r, x + r, y + r), fill=255)

    def rrect(self, x0, y0, x1, y1, r):
        self.d.rounded_rectangle((x0 * self.k, y0 * self.k, x1 * self.k, y1 * self.k), radius=r * self.k, fill=255)

    def disc(self, x, y, r, fill=255):
        self.d.ellipse(((x - r) * self.k, (y - r) * self.k, (x + r) * self.k, (y + r) * self.k), fill=fill)

    def ring(self, x, y, r, w):
        self.d.ellipse(((x - r) * self.k, (y - r) * self.k, (x + r) * self.k, (y + r) * self.k), outline=255, width=max(1, round(w * self.k)))


def rot(pts, a, cx=16, cy=16):
    c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
    return [(cx + (x - cx) * c - (y - cy) * s, cy + (x - cx) * s + (y - cy) * c) for x, y in pts]


ARROW = [(5, 2.6), (5, 22), (9.5, 17.9), (12.2, 24.4), (15.9, 22.8), (13.2, 16.6), (19.2, 16.4)]


def arrow(p): p.poly(ARROW)


def two_way(p, a, half=9.5):
    """A thin double-headed arrow through the middle, turned by a degrees."""
    head = 4.2
    p.line(rot([(16 - half + 2, 16), (16 + half - 2, 16)], a), 1.9)
    p.poly(rot([(16 - half, 16), (16 - half + head, 16 - head), (16 - half + head, 16 + head)], a))
    p.poly(rot([(16 + half, 16), (16 + half - head, 16 - head), (16 + half - head, 16 + head)], a))


def bar(p, a):
    p.line(rot([(16, 8.5), (16, 23.5)], a), 1.9)


def hand(p, fingers):
    """fingers: top y of index, middle, ring, little. The palm and thumb are the same in every hand."""
    xs = (11.6, 15.0, 18.4, 21.8)
    for x, top in zip(xs, fingers):
        p.rrect(x, top, x + 3.4, 20, 1.7)
    p.rrect(11.6, 13.5, 25.2, 26.5, 4.6)
    p.line([(12.6, 20.5), (8.2, 16.2)], 3.3)


def ibeam(p):
    p.line([(16, 7), (16, 25)], 1.5)
    p.line([(13, 6), (15, 7), (17, 7), (19, 6)], 1.5)
    p.line([(13, 26), (15, 25), (17, 25), (19, 26)], 1.5)


def seams(palm):
    """The dark lines of a hand: between the fingers, and on the pointing hand also down the palm."""
    def draw(im, px):
        k = px * SS / BOX
        d = ImageDraw.Draw(im)
        w = max(1, round(0.75 * k))
        lines = [(x, 17.8, x, 21.8) for x in (15.2, 18.4, 21.6)] if palm else [(x, 13.6, x, 18.2) for x in (15, 18.4, 21.8)]
        for x0, y0, x1, y1 in lines:
            d.line((x0 * k, y0 * k, x1 * k, y1 * k), fill=(20, 20, 22, 255), width=w)
            for y in (y0, y1):
                d.ellipse((x0 * k - w / 2, y * k - w / 2, x0 * k + w / 2, y * k + w / 2), fill=(20, 20, 22, 255))
    return draw


def cross(p):
    p.line([(16, 6), (16, 26)], 1.4)
    p.line([(6, 16), (26, 16)], 1.4)


def badge(base, px, kind):
    """A small round badge at the lower right of the arrow: plus (copy), curved arrow (alias), slash (no), ? (help)."""
    k = px * SS / BOX
    d = ImageDraw.Draw(base)
    cx, cy, r = 22.5 * k, 23.5 * k, 5.6 * k
    colour = {"plus": (40, 190, 70), "no": (236, 70, 60), "help": (60, 130, 246), "alias": (90, 90, 96), "menu": (90, 90, 96)}[kind]
    d.ellipse((cx - r - k * .9, cy - r - k * .9, cx + r + k * .9, cy + r + k * .9), fill=(255, 255, 255, 255))
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=colour + (255,))
    w = max(1, round(1.5 * k))
    a = 3.0 * k
    if kind == "plus":
        d.line((cx - a, cy, cx + a, cy), fill="white", width=w); d.line((cx, cy - a, cx, cy + a), fill="white", width=w)
    elif kind == "no":
        d.line((cx - a * .75, cy - a * .75, cx + a * .75, cy + a * .75), fill="white", width=w)
    elif kind == "help":
        d.arc((cx - a * .7, cy - a, cx + a * .7, cy + a * .2), 200, 100, fill="white", width=w)
        d.ellipse((cx - w * .6, cy + a * .55, cx + w * .6, cy + a * .55 + w * 1.2), fill="white")
    elif kind == "alias":
        d.arc((cx - a, cy - a * .6, cx + a * .8, cy + a * 1.4), 180, 300, fill="white", width=w)
        d.polygon(((cx + a * .9, cy - a * .9), (cx + a * .9, cy + a * .3), (cx - a * .1, cy - a * .5)), fill="white")
    else:
        for i in (-1, 0, 1):
            d.line((cx - a * .8, cy + i * a * .6, cx + a * .8, cy + i * a * .6), fill="white", width=max(1, w - 1))


def spinner(base, px, frame, cx=16, cy=16, r=7.5):
    """The busy sign: a turning disc of curved colour blades with a glassy top light (our own drawing)."""
    k = px * SS / BOX
    side = int(round(2 * r * k)) + 2
    disc = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    put = disc.load()
    stops = [(255, 69, 58), (255, 159, 10), (255, 214, 10), (48, 209, 88), (10, 132, 255), (191, 90, 242)]
    mid, rad = side / 2, r * k
    for y in range(side):
        for x in range(side):
            dx, dy = x + 0.5 - mid, y + 0.5 - mid
            d = math.hypot(dx, dy) / rad
            if d > 1:
                continue
            t = ((math.atan2(dy, dx) / (2 * math.pi) + d * 0.17 - frame / 36) * len(stops)) % len(stops)
            i = int(t)
            f = min(1.0, max(0.0, (t - i - 0.7) / 0.3))
            c = [stops[i][n] * (1 - f) + stops[(i + 1) % len(stops)][n] * f for n in range(3)]
            light = max(0.0, 1 - math.hypot(dx / rad, dy / rad + 0.45)) * 0.45 + max(0.0, 0.25 - d) * 1.6
            put[x, y] = tuple(int(v + (255 - v) * min(1.0, light)) for v in c) + (255,)
    at = (int(round(cx * k - mid)), int(round(cy * k - mid)))
    ImageDraw.Draw(base).ellipse((cx * k - rad - 0.7 * k, cy * k - rad - 0.7 * k, cx * k + rad + 0.7 * k, cy * k + rad + 0.7 * k), fill=(255, 255, 255, 235))
    base.alpha_composite(disc, at)


def soften(mask, radius):
    """Round every corner of a mask, inside and out."""
    return mask.filter(ImageFilter.GaussianBlur(radius)).point(lambda v: max(0, min(255, (v - 128) * 6 + 128)))


def render(px, draw, light=False, extra=None, edge=1.15):
    """Mask -> shadow, edge and body. light: white body with a dark edge (hands)."""
    pen = Pen(px)
    if draw:
        draw(pen)
    k = px * SS / BOX
    mask = soften(pen.im, 0.45 * k) if draw else pen.im
    grow = max(3, int(round(edge * k)) * 2 + 1)
    outer = soften(mask.filter(ImageFilter.MaxFilter(grow)), 0.55 * k)
    out = Image.new("RGBA", mask.size, (0, 0, 0, 0))
    shadow = Image.new("L", mask.size, 0)
    shadow.paste(outer, (0, int(1.1 * k)))
    shadow = shadow.filter(ImageFilter.GaussianBlur(1.3 * k)).point(lambda v: int(v * 0.38))
    out.paste((0, 0, 0, 255), (0, 0), shadow)
    body, rim = ((255, 255, 255, 255), (20, 20, 22, 255)) if light else ((16, 16, 18, 255), (255, 255, 255, 255))
    out.paste(rim, (0, 0), outer)
    out.paste(body, (0, 0), mask)
    if extra:
        extra(out, px)
    return out.resize((px, px), Image.LANCZOS)


def xcursor(path, frames):
    """frames: list of (nominal size, image, hot x, hot y, delay ms)."""
    toc, chunks = [], []
    pos = 16 + 12 * len(frames)
    for nominal, im, hx, hy, delay in frames:
        w, h = im.size
        px = im.convert("RGBA").tobytes("raw", "BGRA")
        pre = bytearray(px)                      # premultiplied alpha, as the format wants
        for i in range(0, len(pre), 4):
            a = pre[i + 3]
            if a != 255:
                pre[i] = pre[i] * a // 255; pre[i + 1] = pre[i + 1] * a // 255; pre[i + 2] = pre[i + 2] * a // 255
        chunk = struct.pack("<9I", 36, 0xFFFD0002, nominal, 1, w, h, hx, hy, delay) + bytes(pre)
        toc.append(struct.pack("<3I", 0xFFFD0002, nominal, pos))
        chunks.append(chunk)
        pos += len(chunk)
    with open(path, "wb") as f:
        f.write(b"Xcur" + struct.pack("<3I", 16, 0x10000, len(frames)) + b"".join(toc) + b"".join(chunks))


# name: (draw, hot spot in grid units, light body, extra layer, other names for the same pointer)
SET = {
    "default": (arrow, (5, 3), False, None, ["left_ptr", "arrow", "top_left_arrow"]),
    "text": (ibeam, (16, 16), False, None, ["xterm", "ibeam"]),
    "vertical-text": (lambda p: (p.line([(7, 16), (25, 16)], 1.5), p.line([(6, 13), (7, 15), (7, 17), (6, 19)], 1.5), p.line([(26, 13), (25, 15), (25, 17), (26, 19)], 1.5)), (16, 16), False, None, []),
    "pointer": (lambda p: hand(p, (4.5, 11.5, 12.5, 13.8)), (13.3, 5), True, seams(True), ["hand1", "hand2", "pointing_hand", "hand"]),
    "grab": (lambda p: hand(p, (9.5, 8.2, 9, 11)), (17, 14), True, seams(False), ["openhand", "hand3"]),
    "grabbing": (lambda p: hand(p, (12.8, 12, 12.4, 13.4)), (17, 15), True, None, ["closedhand", "dnd-move", "dnd-none"]),
    "crosshair": (cross, (16, 16), False, None, ["cross", "tcross", "cell", "plus"]),
    "ew-resize": (lambda p: two_way(p, 0), (16, 16), False, None, ["h_double_arrow", "sb_h_double_arrow", "e-resize", "w-resize", "left_side", "right_side", "size_hor"]),
    "ns-resize": (lambda p: two_way(p, 90), (16, 16), False, None, ["v_double_arrow", "sb_v_double_arrow", "n-resize", "s-resize", "top_side", "bottom_side", "size_ver"]),
    "nwse-resize": (lambda p: two_way(p, 45), (16, 16), False, None, ["nw-resize", "se-resize", "top_left_corner", "bottom_right_corner", "size_fdiag"]),
    "nesw-resize": (lambda p: two_way(p, -45), (16, 16), False, None, ["ne-resize", "sw-resize", "top_right_corner", "bottom_left_corner", "size_bdiag"]),
    "col-resize": (lambda p: (two_way(p, 0), bar(p, 0)), (16, 16), False, None, ["split_h"]),
    "row-resize": (lambda p: (two_way(p, 90), bar(p, 90)), (16, 16), False, None, ["split_v"]),
    "move": (lambda p: (two_way(p, 0), two_way(p, 90)), (16, 16), False, None, ["all-scroll", "fleur", "size_all"]),
    "not-allowed": (lambda p: (p.ring(16, 16, 8.5, 2.2), p.line([(10.3, 10.3), (21.7, 21.7)], 2.2)), (16, 16), False, None, ["forbidden", "crossed_circle", "no-drop", "dnd-no-drop"]),
    "copy": (arrow, (5, 3), False, lambda im, px: badge(im, px, "plus"), ["dnd-copy"]),
    "alias": (arrow, (5, 3), False, lambda im, px: badge(im, px, "alias"), ["link", "dnd-link"]),
    "help": (arrow, (5, 3), False, lambda im, px: badge(im, px, "help"), ["question_arrow", "whats_this"]),
    "context-menu": (arrow, (5, 3), False, lambda im, px: badge(im, px, "menu"), []),
    "zoom-in": (lambda p: (p.ring(14, 14, 7.5, 2), p.line([(19.5, 19.5), (25, 25)], 2.6), p.line([(10.8, 14), (17.2, 14)], 1.6), p.line([(14, 10.8), (14, 17.2)], 1.6)), (14, 14), False, None, []),
    "zoom-out": (lambda p: (p.ring(14, 14, 7.5, 2), p.line([(19.5, 19.5), (25, 25)], 2.6), p.line([(10.8, 14), (17.2, 14)], 1.6)), (14, 14), False, None, []),
}
MOVING = {
    "wait": (None, (16, 16), lambda f: (lambda im, px: spinner(im, px, f * 3)), ["watch"]),
    "progress": (arrow, (5, 3), lambda f: (lambda im, px: spinner(im, px, f * 3, 23, 23, 5.2)), ["left_ptr_watch", "half-busy"]),
}


def main(out):
    folder = os.path.join(out, "cursors")
    os.makedirs(folder, exist_ok=True)
    for name in os.listdir(folder):
        os.remove(os.path.join(folder, name))
    for name, (draw, hot, light, extra, more) in SET.items():
        frames = []
        for n in SIZES:
            px = n * BOX // 24
            frames.append((n, render(px, draw, light, extra), round(hot[0] * px / BOX), round(hot[1] * px / BOX), 0))
        xcursor(os.path.join(folder, name), frames)
        for other in more:
            os.symlink(name, os.path.join(folder, other))
    for name, (draw, hot, extra, more) in MOVING.items():
        frames = []
        for n in SIZES:
            px = n * BOX // 24
            for f in range(12):
                frames.append((n, render(px, draw, False, extra(f)), round(hot[0] * px / BOX), round(hot[1] * px / BOX), 70))
        xcursor(os.path.join(folder, name), frames)
        for other in more:
            os.symlink(name, os.path.join(folder, other))
    with open(os.path.join(out, "index.theme"), "w") as f:
        f.write("[Icon Theme]\nName=WacOS\nComment=WacOS pointers\nInherits=breeze_cursors\n")
    # a sheet of every pointer, to look at
    sheet = Image.new("RGBA", (64 * 8, 64 * 3), (120, 150, 190, 255))
    for i, name in enumerate(list(SET) + list(MOVING)):
        e = SET.get(name)
        im = render(64, e[0], e[2], e[3]) if e else render(64, MOVING[name][0], False, MOVING[name][2](3))
        sheet.alpha_composite(im, ((i % 8) * 64, (i // 8) * 64))
    sheet.save("/tmp/cursors.png")


main(sys.argv[1])
