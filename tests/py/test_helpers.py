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


class Proxy(unittest.TestCase):
    def set_host(self, typed):
        import os
        with tempfile.TemporaryDirectory() as d:
            env = dict(os.environ, XDG_CONFIG_HOME=d, PATH=d)   # no KDE or GNOME tools: the file is written directly
            tool = [sys.executable, str(BIN / "wacos-setting")]
            subprocess.run(tool + ["set", "proxy-host", typed], env=env, check=True)
            out = subprocess.run(tool + ["get", "proxy-host", "proxy-port"], env=env, check=True, capture_output=True, text=True)
            import json
            return json.loads(out.stdout)

    def test_an_address_typed_with_http_and_a_port(self):
        self.assertEqual(self.set_host("http://proxy.example.com:3128/"), {"proxy-host": "proxy.example.com", "proxy-port": "3128"})

    def test_a_plain_name(self):
        self.assertEqual(self.set_host("10.0.0.2"), {"proxy-host": "10.0.0.2", "proxy-port": "8080"})


class MacApps(unittest.TestCase):
    def app(self, root, name, info=None):
        import plistlib
        app = Path(root, name)
        (app / "Contents/MacOS").mkdir(parents=True)
        with open(app / "Contents/Info.plist", "wb") as f:
            plistlib.dump(info or {}, f)
        return app

    def module(self, home):
        mac = load("wacos-mac")
        mac.APPS, mac.LAUNCHERS, mac.ICONS, mac.CACHE = [Path(home, n) for n in ("Applications", "launchers", "icons", "cache")]
        mac.refresh_launchers = lambda: None
        return mac

    def test_a_failed_reinstall_keeps_the_old_app(self):
        import os
        with tempfile.TemporaryDirectory() as d:
            mac = self.module(d)
            old = self.app(d + "/Applications", "A.app")
            (old / "keep").write_text("old")
            new = self.app(d + "/new", "A.app")
            os.mkfifo(new / "Contents/pipe")      # cannot be copied
            with self.assertRaises(Exception):
                mac.install(new)
            self.assertEqual((old / "keep").read_text(), "old")

    def test_a_name_cannot_add_lines_to_the_launcher(self):
        with tempfile.TemporaryDirectory() as d:
            mac = self.module(d)
            app = self.app(d, "B.app", {"CFBundleName": "Nice\nExec=evil", "CFBundleIdentifier": "x.y"})
            text = mac.write_launcher(mac.read_app(app)).read_text()
            self.assertEqual([l for l in text.split("\n") if l.startswith("Exec=")], ['Exec=wacos-mac run "%s"' % app])


class SiriDownload(unittest.TestCase):
    def test_a_download_cut_short_is_not_kept(self):
        import io
        siri = load("wacos-siri")

        class Short(io.BytesIO):
            headers = {"Content-Length": "100"}

            def __exit__(self, *a):
                pass

        siri.urllib.request.urlopen = lambda *a, **k: Short(b"only this")
        siri.emit = lambda **e: None
        with tempfile.TemporaryDirectory() as d:
            with self.assertRaises(OSError):
                siri.fetch("https://example.invalid/m", Path(d, "m.gguf"), "m")
            self.assertFalse(Path(d, "m.gguf").exists())


class SpeechDownload(unittest.TestCase):
    def test_a_download_cut_short_is_an_error(self):
        import io
        speech = load("../libexec/wacos-speechd")

        class Short(io.BytesIO):
            headers = {"Content-Length": "100"}

            def __exit__(self, *a):
                pass

        speech.urllib.request.urlopen = lambda *a, **k: Short(b"only this")
        speech.emit = lambda **e: None
        with tempfile.TemporaryDirectory() as d:
            with self.assertRaises(OSError):
                speech.fetch("https://example.invalid/m", Path(d, "m.onnx"), "vad")


class GameMode(unittest.TestCase):
    def test_turning_it_on_twice_still_goes_back(self):
        import os
        with tempfile.TemporaryDirectory() as d:
            tool = Path(d, "powerprofilesctl")
            tool.write_text('#!/bin/sh\n[ "$1" = get ] && cat "%s/mode" || echo "$2" > "%s/mode"\n' % (d, d))
            tool.chmod(0o755)
            Path(d, "mode").write_text("power-saver\n")
            env = dict(os.environ, PATH=d + ":" + os.environ["PATH"], XDG_CACHE_HOME=d)
            for how in ("on", "on", "off"):
                subprocess.run([sys.executable, str(BIN / "wacos-pcm"), "game", how], env=env, check=True, capture_output=True)
            self.assertEqual(Path(d, "mode").read_text().strip(), "power-saver")
