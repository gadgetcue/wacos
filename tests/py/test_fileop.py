import os
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path

TOOL = str(Path(__file__).resolve().parents[2] / "rootfs-overlay/usr/bin/wacos-fileop")


class Compress(unittest.TestCase):
    def setUp(self):
        self.home = tempfile.TemporaryDirectory()
        self.root = Path(self.home.name)

    def tearDown(self):
        self.home.cleanup()

    def run_tool(self, *args):
        return subprocess.run([TOOL, *map(str, args)], env=dict(os.environ, HOME=self.home.name), capture_output=True).returncode

    def test_items_from_different_folders(self):
        one, two = self.root / "a" / "one.txt", self.root / "b" / "two.txt"
        for f in (one, two):
            f.parent.mkdir()
            f.write_text(f.name)
        self.assertEqual(self.run_tool("compress", one, two), 0)
        with zipfile.ZipFile(self.root / "a" / "Archive.zip") as z:
            self.assertEqual(sorted(z.namelist()), ["a/one.txt", "b/two.txt"])

    def test_name_that_starts_with_a_dash(self):
        f = self.root / "-notes.txt"
        f.write_text("x")
        self.assertEqual(self.run_tool("compress", f), 0)
        with zipfile.ZipFile(self.root / "-notes.zip") as z:
            self.assertEqual(z.namelist(), ["-notes.txt"])


if __name__ == "__main__":
    unittest.main()
