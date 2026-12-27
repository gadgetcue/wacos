#!/usr/bin/env python3
"""Draws the WacOS app icons as SVG files.

Original artwork in the layered style Apple's guidelines describe for app icons:
a square tile with continuous rounded corners, a simple gradient background, and a
foreground made of a few filled, overlapping shapes, some of them translucent.
A light rim along the top and bottom edge stands in for the glass highlight.

Usage: gen.py <output folder>
"""
import math
import os
import re
import sys

S = 1024


def squircle(inset=0.0, n=5.0, steps=96):
    """Superellipse outline, the continuous-corner tile shape."""
    a = S / 2 - inset
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        c, s = math.cos(t), math.sin(t)
        x = 512 + a * (abs(c) ** (2 / n)) * (1 if c >= 0 else -1)
        y = 512 + a * (abs(s) ** (2 / n)) * (1 if s >= 0 else -1)
        pts.append("%.1f %.1f" % (x, y))
    return "M" + " L".join(pts) + " Z"


def rect(x, y, w, h, r, fill, op=1.0, extra=""):
    return '<rect x="%g" y="%g" width="%g" height="%g" rx="%g" fill="%s" fill-opacity="%g" %s/>' % (x, y, w, h, r, fill, op, extra)


def circle(x, y, r, fill, op=1.0):
    return '<circle cx="%g" cy="%g" r="%g" fill="%s" fill-opacity="%g"/>' % (x, y, r, fill, op)


def poly(points, fill, op=1.0, soft=40):
    """Filled polygon with rounded corners (a same-colour round-joined outline)."""
    p = " ".join("%g,%g" % pt for pt in points)
    return ('<polygon points="%s" fill="%s" fill-opacity="%g" stroke="%s" stroke-opacity="%g" stroke-width="%g" stroke-linejoin="round"/>'
            % (p, fill, op, fill, op, soft))


def line(points, colour, width, op=1.0):
    p = " ".join("%g,%g" % pt for pt in points)
    return ('<polyline points="%s" fill="none" stroke="%s" stroke-opacity="%g" stroke-width="%g" stroke-linecap="round" stroke-linejoin="round"/>'
            % (p, colour, op, width))


def icon(stops, body):
    """stops: background gradient as (offset, colour) pairs, top to bottom."""
    grad = "".join('<stop offset="%g" stop-color="%s"/>' % s for s in stops)
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {S} {S}" width="{S}" height="{S}">
<defs>
<linearGradient id="bg" x1="0" y1="0" x2="0" y2="1">{grad}</linearGradient>
<linearGradient id="rim" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#fff" stop-opacity="0.75"/><stop offset="0.22" stop-color="#fff" stop-opacity="0.08"/>
<stop offset="0.72" stop-color="#fff" stop-opacity="0.04"/><stop offset="1" stop-color="#fff" stop-opacity="0.38"/>
</linearGradient>
<linearGradient id="sheen" x1="0" y1="0" x2="0" y2="1">
<stop offset="0" stop-color="#fff" stop-opacity="0.20"/><stop offset="0.5" stop-color="#fff" stop-opacity="0"/>
<stop offset="1" stop-color="#000" stop-opacity="0.10"/>
</linearGradient>
</defs>
<path d="{squircle()}" fill="url(#bg)"/>
<path d="{squircle()}" fill="url(#sheen)"/>
{body}
<path d="{squircle(7)}" fill="none" stroke="url(#rim)" stroke-width="14"/>
</svg>
'''


def lift(shape, dy=14, op=0.16):
    """The shape with a soft shadow under it (two faint offset copies: Qt's SVG renderer has no blur)."""
    dark = re.sub(r'(fill|stroke)="(?!none)[^"]*"', r'\1="#000"', shape)
    return "".join('<g transform="translate(0 %g)" opacity="%g">%s</g>' % (dy * k, op * a, dark) for k, a in ((0.6, 0.7), (1.4, 0.35))) + shape


def path(d, fill, op=1.0):
    return '<path d="%s" fill="%s" fill-opacity="%g"/>' % (d, fill, op)


def text(x, y, size, what, colour):
    return ('<text x="%g" y="%g" font-family="Inter, sans-serif" font-size="%g" font-weight="600" text-anchor="middle" fill="%s">%s</text>'
            % (x, y, size, colour, what))


def fade(name, top, bottom):
    return ('<defs><linearGradient id="%s" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/>'
            '<stop offset="1" stop-color="%s"/></linearGradient></defs>' % (name, top, bottom))


def two(top, bottom):
    return [(0, top), (1, bottom)]


def band(colour, at, rest_top, rest_bottom):
    """A coloured band across the top of the tile, then the main gradient."""
    return [(0, colour), (at, colour), (at, rest_top), (1, rest_bottom)]


WHITE = "#ffffff"
ICONS = {}

# Applications: a search field over a grid of coloured tiles.
ICONS["apps"] = icon(two("#ffffff", "#f2f2f4"),
    rect(154, 190, 716, 186, 93, "#bfc0c4") + '<circle cx="262" cy="272" r="38" fill="none" stroke="#fff" stroke-width="22"/>' + line([(292, 302), (328, 338)], WHITE, 24)
    + "".join(lift(rect(188 + (i % 3) * 244, 452 + (i // 3) * 222, 160, 160, 44, c), 10) for i, c in enumerate(("#45a8fa", "#62cc5c", "#ee4b62", "#f79a37", "#9d55d8", "#a5a5a8"))))

# Files: a folder, back panel showing through the front.
ICONS["files"] = icon(two("#5cc8fb", "#3f97f3"),
    rect(196, 262, 290, 150, 52, WHITE, 0.55) + rect(196, 318, 632, 440, 60, WHITE, 0.55)
    + rect(196, 400, 632, 380, 64, WHITE, 0.96))

# Web: a compass.
ICONS["web"] = icon(two("#ffffff", "#e3e7ef"),
    '<defs><linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#52c1ff"/><stop offset="1" stop-color="#0a5fe6"/></linearGradient></defs>'
    + '<circle cx="512" cy="512" r="344" fill="url(#sea)"/>'
    + "".join('<rect x="506" y="%d" width="12" height="%d" rx="6" fill="#fff" fill-opacity="0.75" transform="rotate(%d 512 512)"/>'
              % (188, 44 if a % 90 else 70, a) for a in range(0, 360, 30))
    + '<polygon points="716,308 556,556 468,468" fill="#ff4d4d"/><polygon points="308,716 556,556 468,468" fill="#ffffff"/>')

# Settings: a fine-toothed wheel around a smaller one.
def cog(teeth, r, depth, colour):
    pts = []
    for i in range(teeth * 4):
        a = 2 * math.pi * (i + 0.5) / (teeth * 4)
        d = r if i % 4 < 2 else r - depth
        pts.append((round(512 + d * math.cos(a), 1), round(512 + d * math.sin(a), 1)))
    return poly(pts, colour, 1, 10)


def ring(r, width, colour):
    return '<circle cx="512" cy="512" r="%g" fill="none" stroke="%s" stroke-width="%g"/>' % (r, colour, width)


ICONS["settings"] = icon(two("#a6a6ab", "#737378"),
    lift(cog(32, 392, 46, "#f1f1f3"), 18) + circle(512, 512, 296, "#85858b") + cog(20, 222, 40, "#d4d4d8") + circle(512, 512, 130, "#8d8d93")
    + lift("".join(line([(512, 512), (512 + 300 * math.cos(math.radians(a)), 512 + 300 * math.sin(math.radians(a)))], "#e9e9ec", 58) for a in (90, 210, 330)), 10)
    + circle(512, 512, 70, "#e9e9ec") + circle(512, 512, 30, "#77777d"))

# Terminal: prompt and cursor.
PROMPT = icon(two("#232325", "#0e0e0f"), line([(196, 232), (326, 322), (196, 412)], WHITE, 52) + rect(402, 476, 212, 38, 14, "#8e8e93"))
ICONS["term"] = PROMPT

# Notes: a yellow header over a lined page.
ICONS["notes"] = icon(band("#ffd43a", 0.27, "#ffffff", "#eeeff3"),
    "".join(rect(184, y, w, 40, 20, "#b9bdc9") for y, w in ((392, 656), (522, 656), (652, 656), (782, 380))))

# Text editors: a ruled sheet with a red margin.
RULED = icon(two("#ffffff", "#f4f4f5"),
    "".join(rect(14, y, 996, 18, 0, "#c4c4c7") for y in (244, 500, 756)) + rect(250, 6, 16, 1012, 0, "#e8837f"))
ICONS["pen"] = RULED

# Calculator: a dark handset on silver.
keys = "".join(lift(circle(380 + c * 132, 494 + r * 134, 50, "#f59331" if c == 2 else "#d5d5d7"), 8) for r in range(3) for c in range(3))
ICONS["calc"] = icon(two("#d9d9db", "#bdbdc0"), lift(rect(254, 130, 516, 764, 84, "#333336"), 20) + rect(314, 192, 396, 196, 36, "#77777b") + keys)

# Calendar: a red header and a month of dots.
days = ""
for r in range(4):
    for c in range(7):
        if (r == 0 and c < 2) or (r == 3 and c > 4):
            continue
        days += circle(182 + c * 110, 432 + r * 138, 46 if (r, c) == (2, 4) else 24, "#ea4b47" if (r, c) == (2, 4) else "#111113")
ICONS["cal"] = icon(band("#ec5450", 0.25, "#ffffff", "#f3f3f4"), days)

# Reminders: three ticked rows.
rows = ""
for i, col in enumerate(("#3b8dff", "#ff453a", "#ff9f0a")):
    y = 300 + i * 212
    rows += circle(270, y, 66, col) + circle(270, y, 44, WHITE) + circle(270, y, 26, col) + rect(388, y - 22, 440, 44, 22, "#b9bdc9")
ICONS["remind"] = icon(two("#ffffff", "#eceef2"), rows)

# Activity Monitor: a trace across a dark grid, with a bright point at its head.
wave = [(20, 560), (90, 610), (150, 640), (190, 170), (250, 850), (300, 600), (372, 580), (430, 620), (520, 450), (610, 610), (680, 520), (720, 600), (790, 590), (880, 610)]
ICONS["activity"] = icon(two("#242426", "#0c0c0d"),
    "".join(rect(x, 6, 14, 1012, 0, "#2f3a33", 0.7) for x in (262, 505, 748)) + "".join(rect(6, y, 1012, 14, 0, "#2f3a33", 0.7) for y in (262, 505, 748))
    + line(wave, "#6fdc95", 34) + circle(880, 610, 74, "#ffffff", 0.18) + circle(880, 610, 34, WHITE))

# Photos: a wheel of overlapping translucent discs.
ICONS["photos"] = icon(two("#ffffff", "#f3f3f4"),
    "".join(circle(512 + 208 * math.cos(math.radians(a - 90)), 512 + 208 * math.sin(math.radians(a - 90)), 176, c, 0.72)
            for a, c in zip(range(0, 360, 60), ("#f7941e", "#f4d13b", "#4cc76b", "#2f9fe8", "#9a6fd8", "#ee5a78"))))

# Archive: a box with a zip.
ICONS["archive"] = icon(band("#edd0a2", 0.30, "#d9b480", "#a9743f"),
    rect(482, 0, 60, 640, 0, "#5b3d1e", 0.45) + rect(430, 560, 164, 210, 44, "#f6f6f8") + rect(478, 640, 68, 80, 24, "#a9743f"))

# Code Editor: angle brackets.
ICONS["code"] = icon(two("#bda6ff", "#5f3bdc"),
    line([(390, 330), (222, 512), (390, 694)], WHITE, 66) + line([(634, 330), (802, 512), (634, 694)], WHITE, 66)
    + line([(566, 286), (458, 738)], WHITE, 54, 0.7))

# Android: the robot's head.
ICONS["android"] = icon(two("#84ecab", "#12963f"),
    line([(392, 372), (336, 276)], WHITE, 34) + line([(632, 372), (688, 276)], WHITE, 34)
    + '<path d="M252 640 A260 260 0 0 1 772 640 Z" fill="#fff"/>' + circle(404, 520, 34, "#1aa64b") + circle(620, 520, 34, "#1aa64b")
    + rect(252, 676, 520, 110, 44, WHITE, 0.7))

# Windows apps: four panes.
ICONS["win"] = icon(two("#7ccbff", "#1a63d8"),
    rect(232, 232, 262, 262, 48, WHITE, 0.96) + rect(530, 232, 262, 262, 48, WHITE, 0.78)
    + rect(232, 530, 262, 262, 48, WHITE, 0.78) + rect(530, 530, 262, 262, 48, WHITE, 0.6))

# Install and App Store: an arrow into a tray.
ICONS["down"] = icon(two("#6bc0ff", "#1560e2"),
    rect(466, 212, 92, 330, 46, WHITE) + poly([(352, 500), (672, 500), (512, 668)], WHITE, 1, 56) + rect(252, 762, 520, 72, 36, WHITE, 0.7))

# Trash: a bin.
ICONS["trash"] = icon(two("#b1b7c4", "#515764"),
    rect(432, 216, 160, 90, 36, WHITE, 0.7) + rect(262, 286, 500, 76, 38, WHITE)
    + poly([(336, 430), (688, 430), (652, 790), (372, 790)], WHITE, 0.92, 50)
    + "".join(rect(x, 470, 34, 280, 17, "#6f7583", 0.8) for x in (418, 495, 572)))

# Games: a rocket.
ICONS["games"] = icon(two("#ee5645", "#e83a38"),
    lift('<g transform="rotate(45 512 512)">'
         + path("M512 120 C640 220 668 380 640 640 L384 640 C356 380 384 220 512 120 Z", "#fbe3df")
         + path("M384 470 C290 530 262 640 270 740 L400 650 Z", "#f7b9b2") + path("M640 470 C734 530 762 640 754 740 L624 650 Z", "#f7b9b2")
         + circle(512, 348, 66, "#e8433e") + path("M430 668 C430 790 472 850 512 900 C552 850 594 790 594 668 Z", "#ffd0ca", 0.85)
         + '</g>', 20))

# Clock: a square white face.
ticks = ""
for i in range(60):
    a = math.radians(i * 6)
    c, sn = math.sin(a), -math.cos(a)
    edge = 436 / max((abs(c) ** 4 + abs(sn) ** 4) ** 0.25, 1e-6)
    long = i % 5 == 0
    inner = edge - (100 if long else 56)
    ticks += line([(512 + c * inner, 512 + sn * inner), (512 + c * edge, 512 + sn * edge)], "#3f3f42" if long else "#b7b7bb", 18 if long else 10)
ICONS["clock"] = icon(two("#ffffff", "#f3f3f4"),
    ticks + text(512, 282, 132, "12", "#2c2c2e") + text(762, 558, 132, "3", "#2c2c2e") + text(512, 834, 132, "6", "#2c2c2e") + text(262, 558, 132, "9", "#2c2c2e")
    + lift(line([(512, 512), (316, 370)], "#111113", 44) + line([(512, 512), (810, 296)], "#111113", 36), 10)
    + line([(512, 420), (512, 900)], "#f7922f", 16) + circle(512, 512, 32, "#111113") + circle(512, 512, 14, "#f7922f"))

# Music: a beamed pair of notes.
NOTE = ('<g transform="translate(0 4)">' + poly([(430, 270), (746, 170), (746, 290), (430, 390)], "url(#ink)", 1, 26)
        + rect(417, 280, 66, 440, 20, "url(#ink)") + rect(693, 190, 66, 450, 20, "url(#ink)")
        + '<ellipse cx="368" cy="724" rx="120" ry="90" fill="url(#ink)" transform="rotate(-20 368 724)"/>'
        + '<ellipse cx="644" cy="640" rx="120" ry="90" fill="url(#ink)" transform="rotate(-20 644 640)"/></g>')
ICONS["music"] = icon(two("#ffffff", "#f3f3f4"), fade("ink", "#000000", "#38383b") + NOTE)

# Weather: a sun behind a frosted cloud.
CLOUD = "M300 800 C190 800 130 724 130 644 C130 556 204 494 290 500 C316 396 404 340 500 352 C596 364 660 436 668 528 C756 520 830 578 830 662 C830 744 764 800 680 800 Z"
ICONS["weather"] = icon(two("#4f9bf5", "#3672d8"),
    fade("sun", "#ffd35a", "#f7a922") + fade("cloud", "#f4f9ff", "#9cc0f0")
    + lift(circle(664, 376, 186, "url(#sun)"), 14) + lift(path(CLOUD, "url(#cloud)", 0.94), 18))

ICONS["textedit"] = RULED

# Preview: a picture with a loupe over it.
ICONS["preview"] = icon(two("#8fd3ff", "#2a6fd6"),
    rect(180, 230, 560, 480, 60, WHITE) + circle(330, 370, 56, "#ffb340") + poly([(230, 650), (400, 470), (500, 560), (580, 500), (690, 650)], "#34a853")
    + circle(640, 610, 160, "#cfeaff", 0.75) + '<circle cx="640" cy="610" r="170" fill="none" stroke="#3a3d46" stroke-width="44"/>' + line([(765, 735), (860, 830)], "#3a3d46", 70))

# Voice Memos: a sound wave, red up to the playing line and white after it.
ICONS["voicememos"] = icon(two("#232325", "#0c0c0d"),
    "".join(line([(x, 512 - h / 2), (x, 512 + h / 2)], "#ea4a40", 22) for x, h in zip(range(100, 461, 45), (50, 100, 190, 260, 520, 330, 430, 250, 150)))
    + "".join(line([(x, 512 - h / 2), (x, 512 + h / 2)], WHITE, 22) for x, h in zip(range(580, 941, 45), (170, 260, 120, 210, 80, 130, 50, 30, 30)))
    + rect(508, 90, 20, 844, 10, "#4a8ef7") + circle(518, 100, 40, "#4a8ef7") + circle(518, 924, 40, "#4a8ef7"))

ICONS["terminal"] = PROMPT

# PC Manager: a gauge.
ICONS["pcmanager"] = icon(two("#4bd2a0", "#0d7a63"),
    circle(512, 540, 330, WHITE, 0.95) + line([(318, 660), (284, 540), (318, 420), (398, 340), (512, 308)], "#32d74b", 56)
    + line([(512, 308), (626, 340), (706, 420)], "#ffd60a", 56) + line([(706, 420), (740, 540), (706, 660)], "#ff453a", 56)
    + line([(512, 560), (640, 430)], "#1c1c1f", 44) + circle(512, 560, 56, "#1c1c1f"))

# Sheets: a table with a coloured header.
ICONS["sheets"] = icon(two("#5fd97a", "#14853b"),
    rect(196, 212, 632, 600, 66, WHITE) + rect(196, 212, 632, 150, 66, "#0f6b2e") + rect(196, 300, 632, 62, 0, "#0f6b2e")
    + "".join(rect(196, y, 632, 14, 0, "#bfe3c8") for y in (500, 640)) + "".join(rect(x, 362, 14, 450, 0, "#bfe3c8") for x in (400, 620)))

# Stickies: three little notes.
ICONS["stickies"] = icon(two("#ffffff", "#f3f3f4"),
    lift(rect(472, 152, 388, 388, 66, "#e590c8"), 16) + lift(rect(140, 222, 440, 440, 74, "#8ecf6c"), 16)
    + lift(rect(298, 374, 500, 500, 82, "#f8da4a", 0.97), 20)
    + '<path d="M368 520 C400 440 440 440 440 500 C440 560 470 520 500 490 C530 470 540 540 580 530 C620 500 660 530 724 510" fill="none" stroke="#a88a1c" stroke-width="30" stroke-linecap="round"/>'
    + rect(366, 636, 364, 30, 15, "#c9ad2e") + rect(366, 744, 364, 30, 15, "#c9ad2e"))

# Emoji: a smiling face.
ICONS["emoji"] = icon(two("#ffe066", "#ffb300"),
    circle(512, 512, 330, "#ffd21f") + circle(400, 440, 48, "#5a3b00") + circle(624, 440, 48, "#5a3b00")
    + line([(352, 610), (420, 690), (512, 718), (604, 690), (672, 610)], "#5a3b00", 56))

# Teleprompter: lines of a script under a camera.
ICONS["teleprompter"] = icon(two("#3a3c45", "#101114"),
    rect(392, 156, 240, 76, 38, "#000000") + circle(512, 194, 18, "#32d74b")
    + "".join(rect(212 + i * 30, 330 + i * 130, 600 - i * 60, 66, 33, WHITE, 1 - i * 0.24) for i in range(4)))

# File Share: one arrow up, one down.
ICONS["fileshare"] = icon(two("#5ec8ff", "#1767d8"),
    line([(370, 740), (370, 300)], WHITE, 76) + line([(250, 420), (370, 290), (490, 420)], WHITE, 76)
    + line([(654, 284), (654, 724)], WHITE, 76, 0.75) + line([(534, 604), (654, 734), (774, 604)], WHITE, 76, 0.75))

# Phone: a handset.
ICONS["phone"] = icon(two("#80ea7c", "#4cc44a"),
    lift(path("M262 196 C292 166 340 170 362 204 L440 322 C458 352 450 388 424 410 L384 448 C436 540 500 604 590 652 L630 612 C654 588 690 582 720 600 L834 674 "
              "C868 696 872 744 842 776 L800 818 C756 862 690 876 628 856 C432 788 252 608 184 412 C164 350 176 284 220 240 Z", WHITE, 0.92), 20))

# App Store: a shopping bag.
ICONS["store"] = icon(two("#3f93f2", "#2f62e2"),
    lift('<path d="M392 420 L392 340 C392 180 632 180 632 340 L632 420" fill="none" stroke="#cfe6ff" stroke-width="56" stroke-linecap="round"/>'
         + path("M258 366 L766 366 L808 790 C812 832 784 858 744 858 L280 858 C240 858 212 832 216 790 Z", WHITE, 0.95), 20)
    + '<path d="M408 486 C420 596 604 596 616 486" fill="none" stroke="#2f7ae8" stroke-width="46" stroke-linecap="round"/>')

# Any other app: a neutral tile under the app's own picture.
ICONS["plain"] = icon(two("#ffffff", "#dde0e8"), "")


def main():
    out = sys.argv[1]
    os.makedirs(out, exist_ok=True)
    for name, svg in ICONS.items():
        with open(os.path.join(out, "wacos-" + name + ".svg"), "w") as f:
            f.write(svg)
    print(len(ICONS), "icons written to", out)


if __name__ == "__main__":
    main()
