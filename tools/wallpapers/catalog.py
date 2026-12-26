#!/usr/bin/env python3
"""Makes the two lists Settings > Wallpaper offers for download, from MacDock's own lists.

usage: catalog.py <MacDock photos/catalog.tsv> <MacDock aerial_catalog.txt> <out folder>

photos.tsv   freely licensed photographs (Unsplash, Wikimedia Commons, ESA/Hubble, ESA/Webb, ESO), one per line:
             file, title, group (still | day), set, moment, photographer, page, licence, address, bytes, crop,
             preview address, second address
aerial.tsv   moving wallpapers, each linked from its maker's own server:
             address | name | time | category | source | lighter copy's address

Only names and addresses are written. No picture, preview or video goes into WacOS: each one is fetched from its
address to the person's own computer when they press its tile.
"""
import re
import sys
from pathlib import Path

WIKI_STEP = 500  # a thumbnail width Wikimedia serves


def preview(url, given):
    if given.startswith("https://"):
        return given.replace("https://thumb.wikimedia.org/", "https://upload.wikimedia.org/")
    if "images.unsplash.com" in url:
        return re.sub(r"w=\d+&h=\d+", "w=480&h=270", re.sub(r"q=\d+", "q=70", url))
    m = re.match(r"https://upload\.wikimedia\.org/wikipedia/commons/(\w/\w\w)/([^/]+)$", url)
    if m:
        return f"https://upload.wikimedia.org/wikipedia/commons/thumb/{m.group(1)}/{m.group(2)}/{WIKI_STEP}px-{m.group(2)}"
    m = re.match(r"https://(?:thumb|upload)\.wikimedia\.org/wikipedia/commons/thumb/(\w/\w\w)/([^/]+)/\d+px-", url)
    if m:
        return f"https://upload.wikimedia.org/wikipedia/commons/thumb/{m.group(1)}/{m.group(2)}/{WIKI_STEP}px-{m.group(2)}"
    return ""


def main():
    photos, aerial, out = Path(sys.argv[1]), Path(sys.argv[2]), Path(sys.argv[3])
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for line in photos.read_text(encoding="utf-8-sig").splitlines():
        f = line.split("\t")
        if len(f) < 10 or not f[8].startswith("https://"):
            continue
        f += [""] * (13 - len(f))
        f[8] = f[8].replace("https://thumb.wikimedia.org/", "https://upload.wikimedia.org/")
        f[12] = f[12].replace("https://thumb.wikimedia.org/", "https://upload.wikimedia.org/")
        f[11] = preview(f[8], f[11])
        rows.append("\t".join(f[:13]))
    (out / "photos.tsv").write_text("\n".join(rows) + "\n", encoding="utf-8")

    clips = []
    for line in aerial.read_text(encoding="utf-8-sig").splitlines():
        p = line.split("|")
        if len(p) != 7:
            continue
        # p[5] is a preview picture kept by a third party: left out. A clip shows its own first frame once it is here.
        clips.append("|".join([p[0], p[1], p[2], p[3], p[4], p[6]]))
    (out / "aerial.tsv").write_text("\n".join(clips) + "\n", encoding="utf-8")
    print(len(rows), "photographs,", len(clips), "clips")


if __name__ == "__main__":
    main()
