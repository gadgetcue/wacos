#!/usr/bin/env python3
"""Draws the wallpapers that ship with WacOS. Every picture is made here from numbers: soft colour fields and layered
hills. Nothing is taken from a photograph or from another system.

usage: gen.py <out folder> [width height]

Colour fields come in a light and a dark version ("name.jpg", "name-dark.jpg"). Hill scenes come at four moments of
the day ("name-dawn.jpg", "-noon", "-afternoon", "-night"); those four are the scene's time-of-day set, and noon and
night double as its light and dark still.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

W, H = 2560, 1440


def rgb(h):
    return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], dtype=np.float32)


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def save(img, path):
    rng = np.random.default_rng(7)
    img = img + rng.uniform(-0.6, 0.6, img.shape[:2] + (1,)).astype(np.float32)  # a breath of grain against banding
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(path, quality=90, subsampling=0)


def field(colours, spots, base):
    """Soft blobs of colour over a base tone. spots: (x, y, radius, colour index, strength)."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    x /= W
    y /= H
    img = np.empty((H, W, 3), np.float32)
    img[:] = rgb(base)
    for sx, sy, r, c, k in spots:
        d = np.sqrt(((x - sx) * (W / H)) ** 2 + (y - sy) ** 2) / r
        a = (smooth(1 - d) * k)[..., None]
        img = img * (1 - a) + rgb(colours[c]) * a
    # a slow diagonal ribbon gives the field a direction
    wave = np.sin((x * 1.6 + y * 0.9) * np.pi * 1.5 + np.sin(y * 4.0) * 0.6)
    img *= (1 + 0.045 * wave)[..., None]
    return img


def ridge(seed, y0, amp, rough):
    """One line of hills across the width: a sum of sines with random phase."""
    rng = np.random.default_rng(seed)
    x = np.linspace(0, 1, W, dtype=np.float32)
    line = np.zeros(W, np.float32)
    for octave in range(1, 7):
        f = rough * 1.9 ** octave
        line += np.sin(x * f * 2 * np.pi + rng.uniform(0, 6.28)) * amp / 1.75 ** octave
    return (y0 + line) * H


def hills(sky, sun, layers, seed, stars=False):
    """Sky gradient, a sun or moon glow, then ridges from far to near. layers: (y0, amplitude, roughness, colour)."""
    y, x = np.mgrid[0:H, 0:W].astype(np.float32)
    t = (y / H)[..., None]
    top, mid, low = (rgb(c) for c in sky)
    img = np.where(t < 0.55, top + (mid - top) * smooth(t / 0.55), mid + (low - mid) * smooth((t - 0.55) / 0.45))
    if stars:
        rng = np.random.default_rng(seed + 99)
        for _ in range(900):
            sx, sy = rng.integers(0, W), int(rng.uniform(0, 0.62) ** 1.4 * H)
            b = rng.uniform(40, 150) * (1 - sy / (0.7 * H))
            img[sy:sy + 2, sx:sx + 2] += b
    sx, sy, sr, sc, sk = sun
    d = np.sqrt((x - sx * W) ** 2 + (y - sy * H) ** 2) / (sr * H)
    glow = (np.exp(-d * d * 0.9) * sk)[..., None]
    img = img * (1 - glow * 0.75) + rgb(sc) * glow * 0.75 + rgb(sc) * (np.clip(1 - d * 6, 0, 1) ** 0.5)[..., None] * 0.55 * min(1.0, sk * 1.6)
    for i, (y0, amp, rough, colour) in enumerate(layers):
        line = ridge(seed + i * 13, y0, amp, rough)
        depth = y - line[None, :]
        a = np.clip(depth / 1.5, 0, 1)[..., None]            # soft edge, one and a half pixels
        shade = 1 - 0.20 * smooth(depth / (0.45 * H))[..., None]  # darker towards the foot
        haze = np.exp(-np.clip(depth, 0, None) / (0.05 * H))[..., None] * 0.20  # mist under each crest
        body = rgb(colour) * shade
        body = body * (1 - haze) + low * haze
        img = img * (1 - a) + body * a
    return img


FIELDS = {
    # name: (colours, base light, base dark, spots)
    "Lagoon": (["#16c5d8", "#2b6ff2", "#7ee8c8", "#0a2a6b"], "#2f8fe6", "#06142e",
               [(0.18, 0.25, 0.75, 0, 0.9), (0.85, 0.2, 0.7, 1, 0.9), (0.6, 0.95, 0.8, 2, 0.75), (0.05, 0.95, 0.6, 3, 0.8)]),
    "Ember": (["#ff8a3c", "#ff3d6e", "#ffd166", "#5a1036"], "#ff6a4a", "#1c0714",
              [(0.2, 0.8, 0.8, 0, 0.9), (0.8, 0.25, 0.75, 1, 0.9), (0.5, 0.05, 0.6, 2, 0.7), (0.98, 0.95, 0.65, 3, 0.8)]),
    "Orchid": (["#b06cff", "#ff7ad9", "#6aa8ff", "#2a1260"], "#9a7cf5", "#100a26",
               [(0.15, 0.2, 0.7, 0, 0.9), (0.75, 0.75, 0.8, 1, 0.85), (0.9, 0.1, 0.6, 2, 0.8), (0.1, 0.95, 0.7, 3, 0.8)]),
    "Meadow": (["#7ad36b", "#1fb59a", "#f1e27a", "#0c3b33"], "#4fbf83", "#061a17",
               [(0.25, 0.3, 0.8, 0, 0.9), (0.8, 0.7, 0.8, 1, 0.9), (0.7, 0.05, 0.55, 2, 0.7), (0.02, 0.9, 0.65, 3, 0.8)]),
    "Slate": (["#8fa3bd", "#52627a", "#c9d3e0", "#1b2230"], "#7c8da6", "#0c1017",
              [(0.2, 0.2, 0.8, 0, 0.8), (0.85, 0.8, 0.8, 1, 0.85), (0.75, 0.1, 0.6, 2, 0.6), (0.05, 0.95, 0.7, 3, 0.8)]),
}

# name: seed, ridges (y0, amplitude, roughness), and per moment: sky (top, middle, horizon), sun, ridge colours far to near
SCENES = {
    "Ridgeline": (11, [(0.50, 0.050, 0.9), (0.60, 0.060, 1.3), (0.70, 0.055, 1.8), (0.82, 0.050, 2.6), (0.93, 0.035, 3.6)], {
        "dawn": (("#2b3a78", "#f08a7a", "#ffd9a8"), (0.30, 0.52, 0.42, "#ffd9a0", 0.8), ["#b88aa6", "#8f6f9c", "#64548a", "#3f3a6e", "#221f47"]),
        "noon": (("#2f7fe0", "#8fc6f5", "#e3f2fb"), (0.62, 0.16, 0.30, "#ffffff", 0.7), ["#9fc0dc", "#6f9fc4", "#4a7fa8", "#2f6184", "#1d4560"]),
        "afternoon": (("#3b5fb3", "#f7a35c", "#ffe0a3"), (0.74, 0.50, 0.45, "#ffcf7a", 0.85), ["#d49a78", "#b0745f", "#84524f", "#573745", "#2e2032"]),
        "night": (("#050a1e", "#111c44", "#27356b"), (0.72, 0.20, 0.16, "#dfe8ff", 0.5), ["#2a3564", "#1f2850", "#161d3d", "#0e132b", "#070a19"]),
    }),
    "Dunes": (23, [(0.55, 0.030, 0.5), (0.64, 0.045, 0.7), (0.76, 0.050, 0.9), (0.90, 0.045, 1.2)], {
        "dawn": (("#3a3f86", "#e88f9a", "#ffd2b0"), (0.24, 0.56, 0.40, "#ffe0b8", 0.8), ["#d59a8e", "#b8786f", "#8f5658", "#5b3644"]),
        "noon": (("#3b8fe0", "#a8d4f2", "#f6ead2"), (0.5, 0.12, 0.30, "#ffffff", 0.7), ["#f0cf9a", "#e0b274", "#c48f52", "#9c6a38"]),
        "afternoon": (("#5a4aa8", "#f58a52", "#ffd28a"), (0.78, 0.54, 0.46, "#ffc266", 0.9), ["#f0a25e", "#d07a44", "#a35435", "#6b3228"]),
        "night": (("#04081a", "#131a40", "#2c2f60"), (0.28, 0.18, 0.15, "#e6ecff", 0.5), ["#3a3560", "#2a274c", "#1b1a37", "#0d0d20"]),
    }),
    "Fjord": (37, [(0.42, 0.090, 0.8), (0.55, 0.080, 1.2), (0.68, 0.050, 1.9), (0.86, 0.030, 0.6)], {
        "dawn": (("#27407a", "#c98aa8", "#ffe1c4"), (0.5, 0.50, 0.40, "#ffe6c8", 0.75), ["#9d93b8", "#70749e", "#4a567f", "#5f7fa6"]),
        "noon": (("#2a78d6", "#9ccdf2", "#eef7fb"), (0.36, 0.14, 0.30, "#ffffff", 0.7), ["#a9c4d6", "#6f9b9a", "#3f7366", "#3f86b8"]),
        "afternoon": (("#40509c", "#ee9a6a", "#ffe2a8"), (0.66, 0.46, 0.44, "#ffd08a", 0.85), ["#c79a8c", "#8f7272", "#5a4e58", "#7a6f8a"]),
        "night": (("#030816", "#0d1c3c", "#1d3a5c"), (0.60, 0.16, 0.15, "#dcefff", 0.5), ["#22355a", "#182846", "#101c33", "#12243f"]),
    }),
}


def main():
    global W, H
    out = Path(sys.argv[1])
    if len(sys.argv) > 3:
        W, H = int(sys.argv[2]), int(sys.argv[3])
    out.mkdir(parents=True, exist_ok=True)
    for name, (colours, light, dark, spots) in FIELDS.items():
        save(field(colours, spots, light), out / f"{name.lower()}.jpg")
        dim = [(x, y, r, c, k * 0.55) for x, y, r, c, k in spots]
        save(field(colours, dim, dark) * 0.85, out / f"{name.lower()}-dark.jpg")
    for name, (seed, ridges, moments) in SCENES.items():
        for moment, (sky, sun, colours) in moments.items():
            layers = [(y0, amp, rough, colours[i]) for i, (y0, amp, rough) in enumerate(ridges)]
            save(hills(sky, sun, layers, seed, stars=moment == "night"), out / f"{name.lower()}-{moment}.jpg")
    print("wallpapers written to", out)


if __name__ == "__main__":
    main()
