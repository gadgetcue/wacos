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


def two(top, bottom):
    return [(0, top), (1, bottom)]


def band(colour, at, rest_top, rest_bottom):
    """A coloured band across the top of the tile, then the main gradient."""
    return [(0, colour), (at, colour), (at, rest_top), (1, rest_bottom)]


WHITE = "#ffffff"
ICONS = {}

# Applications: a grid of coloured tiles on dark glass.
cols = ["#ff5f57", "#ffbd2e", "#28c840", "#3b8dff", "#b46bff", "#ff7ab6", "#5ed1ff", "#ffd66b", "#c5cad6"]
ICONS["apps"] = icon(two("#34363f", "#131417"), "".join(
    rect(206 + (i % 3) * 214, 206 + (i // 3) * 214, 184, 184, 50, cols[i]) for i in range(9)))

# Files: a folder, back panel showing through the front.
ICONS["files"] = icon(two("#74c6ff", "#1668e8"),
    rect(196, 262, 290, 150, 52, WHITE, 0.55) + rect(196, 318, 632, 440, 60, WHITE, 0.55)
    + rect(196, 400, 632, 380, 64, WHITE, 0.96))

# Web: a compass.
ICONS["web"] = icon(two("#ffffff", "#e3e7ef"),
    '<defs><linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#52c1ff"/><stop offset="1" stop-color="#0a5fe6"/></linearGradient></defs>'
    + '<circle cx="512" cy="512" r="344" fill="url(#sea)"/>'
    + "".join('<rect x="506" y="%d" width="12" height="%d" rx="6" fill="#fff" fill-opacity="0.75" transform="rotate(%d 512 512)"/>'
              % (188, 44 if a % 90 else 70, a) for a in range(0, 360, 30))
    + '<polygon points="716,308 556,556 468,468" fill="#ff4d4d"/><polygon points="308,716 556,556 468,468" fill="#ffffff"/>')

# Settings: a gear.
gear = "".join('<rect x="452" y="172" width="120" height="680" rx="34" fill="#f3f4f7" transform="rotate(%d 512 512)"/>' % a
               for a in (0, 45, 90, 135))
ICONS["settings"] = icon(two("#c0c4ce", "#585d6a"),
    gear + circle(512, 512, 286, "#f3f4f7") + circle(512, 512, 172, "#7b808d") + circle(512, 512, 84, "#f3f4f7"))

# Terminal: prompt and cursor.
ICONS["term"] = icon(two("#44474f", "#0f1013"),
    line([(262, 366), (424, 512), (262, 658)], WHITE, 68) + rect(486, 624, 276, 68, 34, WHITE, 0.75))

# Notes: a yellow header over a lined page.
ICONS["notes"] = icon(band("#ffd43a", 0.27, "#ffffff", "#eeeff3"),
    "".join(rect(184, y, w, 40, 20, "#b9bdc9") for y, w in ((392, 656), (522, 656), (652, 656), (782, 380))))

# Text Editor: a page and a pen.
ICONS["pen"] = icon(two("#ffffff", "#e9ebf1"),
    "".join(rect(184, y, w, 40, 20, "#c3c7d2") for y, w in ((250, 656), (380, 520), (510, 360)))
    + '<g transform="rotate(45 620 640)">' + rect(570, 360, 100, 400, 26, "#2f8cff")
    + rect(570, 360, 100, 90, 26, "#1b5fd0") + '<polygon points="570,760 670,760 620,860" fill="#2b2d36"/></g>')

# Calculator: display and keys.
keys = "".join(circle(290 + c * 222, 486 + r * 172, 74, "#ff9f0a" if c == 2 else "#9a9da8") for r in range(3) for c in range(3))
ICONS["calc"] = icon(two("#494b55", "#17181c"), rect(206, 150, 612, 190, 56, "#0b0c0e", 0.6) + rect(560, 220, 200, 50, 25, WHITE, 0.9) + keys)

# Calendar: a red header and a month of days.
days = "".join(circle(254 + c * 172, 470 + r * 150, 44, "#ff453a" if (r, c) == (1, 2) else "#3a3c46", 1 if (r, c) == (1, 2) else 0.8)
               for r in range(3) for c in range(4))
ICONS["cal"] = icon(band("#ff453a", 0.27, "#ffffff", "#eeeff3"), days)

# Reminders: three ticked rows.
rows = ""
for i, col in enumerate(("#3b8dff", "#ff453a", "#ff9f0a")):
    y = 300 + i * 212
    rows += circle(270, y, 66, col) + circle(270, y, 44, WHITE) + circle(270, y, 26, col) + rect(388, y - 22, 440, 44, 22, "#b9bdc9")
ICONS["remind"] = icon(two("#ffffff", "#eceef2"), rows)

# Activity Monitor: a pulse.
ICONS["activity"] = icon(two("#34363f", "#0d0e10"),
    line([(150, 560), (340, 560), (424, 318), (540, 770), (640, 470), (700, 560), (874, 560)], "#32d74b", 50))

# Photos: overlapping translucent hills and a sun.
ICONS["photos"] = icon(two("#ffffff", "#e9ebf1"),
    circle(690, 330, 96, "#ffc933") + poly([(170, 760), (420, 380), (670, 760)], "#ff5f8a", 0.85)
    + poly([(400, 760), (640, 470), (860, 760)], "#3b8dff", 0.8) + poly([(250, 780), (512, 590), (790, 780)], "#28c840", 0.8))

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

# Chess: a pawn.
ICONS["games"] = icon(two("#a3a6b3", "#383a44"),
    poly([(462, 470), (562, 470), (640, 730), (384, 730)], WHITE, 0.92, 40) + circle(512, 356, 122, WHITE)
    + rect(392, 448, 240, 56, 28, WHITE) + rect(312, 742, 400, 84, 40, WHITE))

# Clock.
ICONS["clock"] = icon(two("#3a3c45", "#101114"),
    circle(512, 512, 350, "#f5f5f7") + line([(512, 512), (512, 286)], "#1c1c1f", 40) + line([(512, 512), (660, 600)], "#1c1c1f", 40)
    + line([(512, 512), (380, 690)], "#ff9f0a", 18) + circle(512, 512, 34, "#ff9f0a"))

# Music: a note.
ICONS["music"] = icon(two("#ff6a8d", "#f0284f"),
    rect(420, 250, 60, 420, 20, WHITE) + rect(690, 200, 60, 400, 20, WHITE) + poly([(440, 270), (730, 210), (730, 300), (440, 360)], WHITE, 1, 30)
    + '<ellipse cx="384" cy="676" rx="100" ry="78" fill="#fff"/><ellipse cx="654" cy="606" rx="100" ry="78" fill="#fff"/>')

# Weather: a sun behind a cloud.
ICONS["weather"] = icon(two("#2f7fe0", "#7cc7ff"),
    circle(640, 370, 170, "#ffd60a") + circle(390, 600, 150, WHITE) + circle(560, 540, 190, WHITE, 0.97) + circle(690, 630, 130, WHITE, 0.97) + rect(390, 610, 310, 140, 70, WHITE))

# TextEdit: a ruled sheet with a pencil across it.
ICONS["textedit"] = icon(two("#f4f5f8", "#d8dbe4"),
    rect(222, 170, 500, 690, 60, WHITE) + "".join(rect(290, 280 + i * 100, 360 if i % 3 else 300, 34, 17, "#b9bdc9") for i in range(5))
    + line([(610, 720), (800, 330)], "#ff9f0a", 84) + poly([(575, 760), (600, 680), (655, 710)], "#2b2d33", 1, 16))

# Preview: a picture with a loupe over it.
ICONS["preview"] = icon(two("#8fd3ff", "#2a6fd6"),
    rect(180, 230, 560, 480, 60, WHITE) + circle(330, 370, 56, "#ffb340") + poly([(230, 650), (400, 470), (500, 560), (580, 500), (690, 650)], "#34a853")
    + circle(640, 610, 160, "#cfeaff", 0.75) + '<circle cx="640" cy="610" r="170" fill="none" stroke="#3a3d46" stroke-width="44"/>' + line([(765, 735), (860, 830)], "#3a3d46", 70))

# Voice Memos: a red sound wave on black.
ICONS["voicememos"] = icon(two("#2c2d33", "#0c0c0f"),
    "".join(rect(176 + i * 76, 512 - h / 2, 44, h, 22, "#ff453a" if 2 < i < 7 else WHITE) for i, h in enumerate([80, 180, 130, 330, 480, 300, 420, 160, 230])))

# Terminal: a prompt.
ICONS["terminal"] = icon(two("#44474f", "#0f1013"),
    line([(270, 330), (450, 470), (270, 610)], WHITE, 70) + rect(490, 640, 270, 62, 31, "#32d74b"))

# PC Manager: a gauge.
ICONS["pcmanager"] = icon(two("#4bd2a0", "#0d7a63"),
    circle(512, 540, 330, WHITE, 0.95) + line([(318, 660), (284, 540), (318, 420), (398, 340), (512, 308)], "#32d74b", 56)
    + line([(512, 308), (626, 340), (706, 420)], "#ffd60a", 56) + line([(706, 420), (740, 540), (706, 660)], "#ff453a", 56)
    + line([(512, 560), (640, 430)], "#1c1c1f", 44) + circle(512, 560, 56, "#1c1c1f"))

# Sheets: a table with a coloured header.
ICONS["sheets"] = icon(two("#5fd97a", "#14853b"),
    rect(196, 212, 632, 600, 66, WHITE) + rect(196, 212, 632, 150, 66, "#0f6b2e") + rect(196, 300, 632, 62, 0, "#0f6b2e")
    + "".join(rect(196, y, 632, 14, 0, "#bfe3c8") for y in (500, 640)) + "".join(rect(x, 362, 14, 450, 0, "#bfe3c8") for x in (400, 620)))

# Stickies: two notes, one turned up at the corner.
ICONS["stickies"] = icon(two("#f4f5f8", "#d8dbe4"),
    rect(330, 170, 500, 500, 44, "#7cd4ff") + rect(190, 310, 540, 540, 44, "#ffd83d") + poly([(600, 850), (730, 720), (730, 830)], "#e6b800", 1, 20)
    + "".join(rect(262, 420 + i * 100, 390 - i * 70, 36, 18, "#8a6d00", 0.55) for i in range(3)))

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

# Phone: a handset with a notification.
ICONS["phone"] = icon(two("#6ee58a", "#1a9e45"),
    rect(322, 160, 380, 704, 90, WHITE) + rect(352, 210, 320, 604, 56, "#123b22") + rect(442, 232, 140, 40, 20, "#000000")
    + rect(380, 330, 264, 120, 40, WHITE, 0.95) + circle(428, 390, 24, "#ff453a") + rect(470, 372, 140, 34, 17, "#9aa0ab"))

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
