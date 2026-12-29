import os
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


class Launch(unittest.TestCase):
    """wacos-app with stand-ins for qs and pgrep: one says what it was started with, one says an app is running."""

    def launch(self, *args):
        with tempfile.TemporaryDirectory() as d:
            for name, body in (("qs", 'echo "started open=${WACOS_OPEN:-none}"'), ("pgrep", "exit 0")):
                Path(d, name).write_text("#!/bin/sh\n" + body + "\n")
                Path(d, name).chmod(0o755)
            env = dict(os.environ, PATH=d + ":" + os.environ["PATH"], WACOS_SHELL_DIR=str(ROOT / "shell"), WACOS_OPEN="/tmp/inherited.csv")
            return subprocess.run([ROOT / "rootfs-overlay/usr/bin/wacos-app", *args], env=env, capture_output=True, text=True).stdout.strip()

    def test_new_document_starts_an_empty_window(self):
        self.assertEqual(self.launch("sheets", ""), "started open=none")

    def test_plain_launch_keeps_the_running_copy(self):
        self.assertEqual(self.launch("sheets"), "")
