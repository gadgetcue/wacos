import json
import os
import subprocess
import tempfile
import unittest
import zipfile
from pathlib import Path

TOOL = str(Path(__file__).resolve().parents[2] / "rootfs-overlay/usr/bin/wacos-sheet")


class SaveAs(unittest.TestCase):
    def test_tsv_saved_as_csv_uses_commas(self):
        with tempfile.TemporaryDirectory() as d:
            src, out = Path(d, "in.tsv"), Path(d, "out.csv")
            src.write_text("a\tb\n")
            subprocess.run([TOOL, "save", src, out], input=json.dumps({"rows": [["a", "b"]]}).encode(), env=dict(os.environ, HOME=d), check=True)
            self.assertEqual(out.read_text(), "a,b\n")


def tool(*args, payload=None, home):
    return subprocess.run([TOOL, *map(str, args)], input=json.dumps(payload).encode() if payload else None,
                          env=dict(os.environ, HOME=home, XDG_DATA_HOME=home), check=True, capture_output=True).stdout


def cells(path, home):
    return {(c[0], c[1]): (c[2], c[3]) for c in json.loads(tool("read", path, home=home))["sheets"][0]["cells"]}


def with_sheet(path, rows, home):
    tool("save", path, payload={"edits": {}, "fresh": True}, home=home)
    with zipfile.ZipFile(path) as z:
        parts = {n: z.read(n) for n in z.namelist()}
    part = "xl/worksheets/sheet1.xml"
    parts[part] = parts[part].replace(b"<sheetData/>", b"<sheetData>" + rows.encode() + b"</sheetData>")
    with zipfile.ZipFile(path, "w") as z:
        for n, body in parts.items():
            z.writestr(n, body)


SHARED = ('<row r="1"><c r="A1"><v>1</v></c><c r="B1"><f t="shared" ref="B1:B2" si="0">A1*$A$1+LOG10(A1)&amp;"A1"</f><v>1</v></c></row>'
          '<row r="2"><c r="A2"><v>2</v></c><c r="B2"><f t="shared" si="0"/><v>2</v></c></row>')


class Xlsx(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.home = self.dir.name
        self.file = Path(self.home, "book.xlsx")

    def tearDown(self):
        self.dir.cleanup()

    def test_save_as_over_another_file_replaces_it(self):
        with_sheet(self.file, '<row r="9"><c r="C9"><v>5</v></c></row>', self.home)
        tool("save", self.file, payload={"edits": {"0": [[0, 0, "new"]]}, "fresh": True}, home=self.home)
        self.assertEqual(cells(self.file, self.home), {(0, 0): ("new", "")})

    def test_cells_sharing_a_formula_are_read_with_their_own(self):
        with_sheet(self.file, SHARED, self.home)
        self.assertEqual(cells(self.file, self.home)[(1, 1)][1], '=A2*$A$1+LOG10(A2)&"A1"')

    def test_replacing_the_first_cell_of_a_shared_formula_keeps_the_others(self):
        with_sheet(self.file, SHARED, self.home)
        tool("save", self.file, payload={"edits": {"0": [[0, 1, "7"]]}}, home=self.home)
        got = cells(self.file, self.home)
        self.assertEqual(got[(1, 1)][1], '=A2*$A$1+LOG10(A2)&"A1"')
        with zipfile.ZipFile(self.file) as z:
            self.assertNotIn(b't="shared"', z.read("xl/worksheets/sheet1.xml"))
