import datetime
import importlib.util
import subprocess
import sys
import tempfile
import time
import unittest
from importlib.machinery import SourceFileLoader
from pathlib import Path

BIN = Path(__file__).resolve().parents[2] / "rootfs-overlay/usr/bin"


def load(name):
    loader = SourceFileLoader(name.replace("-", "_"), str(BIN / name))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
    sys.dont_write_bytecode = True
    loader.exec_module(module)
    return module


class Clock(unittest.TestCase):
    def test_a_deleted_first_day_does_not_alert(self):
        day = datetime.date(2027, 1, 4)
        self.assertFalse(load("wacos-clockd").falls_on(day, 2, day, ["2027-01-04"]))

    def test_ringing_does_not_hold_up_what_is_due_next(self):
        clockd = load("wacos-clockd")
        rang = []
        clockd.ring = lambda kind, label, *a: (time.sleep(0.3), rang.append(label))
        begun = time.time()
        clockd.ring_later("alarm", "one", "Radar")
        clockd.ring_later("alarm", "two", "Radar")
        self.assertLess(time.time() - begun, 0.2)
        time.sleep(1)
        self.assertEqual(rang, ["one", "two"])


class Memo(unittest.TestCase):
    @unittest.skipUnless(__import__("shutil").which("ffmpeg"), "needs ffmpeg")
    def test_trim_leaves_a_file_it_cannot_read(self):
        with tempfile.TemporaryDirectory() as d:
            f = Path(d, "memo.wav")
            f.write_bytes(b"not a sound file, but somebody's")
            subprocess.run([BIN / "wacos-memo", "trim", f, "0", "1", "keep"], capture_output=True)
            self.assertEqual(f.read_bytes(), b"not a sound file, but somebody's")


class Pdf(unittest.TestCase):
    def test_convert_keeps_transparency(self):
        try:
            from PIL import Image
        except ImportError:
            self.skipTest("needs Pillow")
        with tempfile.TemporaryDirectory() as d:
            Image.new("RGBA", (4, 4), (255, 0, 0, 0)).save(Path(d, "in.png"))
            subprocess.run([BIN / "wacos-pdf", "convert", Path(d, "in.png"), Path(d, "out.webp")], check=True)
            self.assertEqual(Image.open(Path(d, "out.webp")).convert("RGBA").getpixel((0, 0))[3], 0)
