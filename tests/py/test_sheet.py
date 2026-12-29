import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

TOOL = str(Path(__file__).resolve().parents[2] / "rootfs-overlay/usr/bin/wacos-sheet")


class SaveAs(unittest.TestCase):
    def test_tsv_saved_as_csv_uses_commas(self):
        with tempfile.TemporaryDirectory() as d:
            src, out = Path(d, "in.tsv"), Path(d, "out.csv")
            src.write_text("a\tb\n")
            subprocess.run([TOOL, "save", src, out], input=json.dumps({"rows": [["a", "b"]]}).encode(), env=dict(os.environ, HOME=d), check=True)
            self.assertEqual(out.read_text(), "a,b\n")
