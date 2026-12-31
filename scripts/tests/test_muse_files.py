import base64
import os
from pathlib import Path
import runpy
import shutil
import tempfile
import unittest

# Muse's folder is a scratch one: your real ~/Muse is never touched.
SCRATCH = Path(tempfile.mkdtemp())
os.environ["ALVARIUM_MUSE_FOLDER"] = str(SCRATCH / "Muse")
ROOT = Path(__file__).resolve().parents[2]
module = runpy.run_path(str(ROOT / "scripts/muse-gadget"))
handle = module["handle"]
FOLDER = SCRATCH / "Muse"


class MuseFolderTests(unittest.TestCase):
    def setUp(self):
        shutil.rmtree(FOLDER, ignore_errors=True)
        self.notes = []
        self.outside = SCRATCH / "outside"
        self.outside.mkdir(exist_ok=True)
        (self.outside / "secret.txt").write_text("not for Muse")

    def run_command(self, name, **params):
        return handle(name, params, notify=lambda title, text: self.notes.append((title, text)))

    def test_add_list_and_read(self):
        added = self.run_command("alvarium.files.add", path="notes/soup.md", text="Leek and potato")
        self.assertTrue(added["ok"], added)
        self.assertEqual(added["payload"], {"path": "notes/soup.md", "size": 15})
        self.assertEqual((FOLDER / "notes/soup.md").read_text(), "Leek and potato")
        self.assertEqual(self.notes, [("Muse added a file", "notes/soup.md in your Muse folder")])
        top = self.run_command("alvarium.files.list")["payload"]["entries"]
        self.assertEqual([(entry["name"], entry["type"]) for entry in top], [("notes", "folder")])
        inside = self.run_command("alvarium.files.list", path="notes")["payload"]["entries"]
        self.assertEqual((inside[0]["name"], inside[0]["size"]), ("soup.md", 15))
        read = self.run_command("alvarium.files.read", path="notes/soup.md")["payload"]
        self.assertEqual((read["text"], read["eof"]), ("Leek and potato", True))
        # Nothing half written is left behind.
        self.assertEqual(sorted(p.name for p in (FOLDER / "notes").iterdir()), ["soup.md"])

    def test_never_replaces(self):
        self.run_command("alvarium.files.add", path="list.txt", text="one")
        second = self.run_command("alvarium.files.add", path="list.txt", text="two")
        self.assertEqual(second["payload"]["path"], "list (2).txt")
        self.assertEqual((FOLDER / "list.txt").read_text(), "one")
        self.assertEqual((FOLDER / "list (2).txt").read_text(), "two")

    def test_binary_and_chunks(self):
        data = bytes(range(256)) * 400  # 100 KiB, not text
        added = self.run_command("alvarium.files.add", path="blob.bin", data_b64=base64.b64encode(data).decode())
        self.assertTrue(added["ok"], added)
        got, offset = b"", 0
        while True:
            chunk = self.run_command("alvarium.files.read", path="blob.bin", offset=offset)["payload"]
            got += base64.b64decode(chunk["data_b64"])
            offset = chunk["next_offset"]
            if chunk["eof"]:
                break
        self.assertEqual(got, data)

    def test_text_chunks_split_on_whole_characters(self):
        text = "é" * 40000  # 80000 bytes: the first chunk would end mid-character
        (FOLDER).mkdir(parents=True, exist_ok=True)
        (FOLDER / "long.txt").write_text(text)
        got, offset = "", 0
        while True:
            chunk = self.run_command("alvarium.files.read", path="long.txt", offset=offset)["payload"]
            got += chunk["text"]
            offset = chunk["next_offset"]
            if chunk["eof"]:
                break
        self.assertEqual(got, text)

    def test_nothing_outside_the_folder(self):
        FOLDER.mkdir(parents=True, exist_ok=True)
        (FOLDER / "out").symlink_to(self.outside)
        (FOLDER / "secret-link.txt").symlink_to(self.outside / "secret.txt")
        (FOLDER / ".hidden").write_text("hidden")
        for path in ["../outside/secret.txt", str(self.outside / "secret.txt"), "~/secret.txt",
                     "out/secret.txt", "secret-link.txt", ".hidden", "a\\..\\b", "x\0y"]:
            result = self.run_command("alvarium.files.read", path=path)
            self.assertFalse(result["ok"], path)
            if path != "secret-link.txt":
                added = self.run_command("alvarium.files.add", path=path, text="x")
                self.assertFalse(added["ok"], path)
        self.assertFalse(self.run_command("alvarium.files.list", path="out")["ok"])
        self.assertFalse(self.run_command("alvarium.files.list", path="..")["ok"])
        # Links and hidden files aren't listed at all.
        self.assertEqual(self.run_command("alvarium.files.list")["payload"]["entries"], [])
        self.assertEqual(self.notes, [])
        # Adding under a link's name makes a new file beside it; the link isn't followed.
        added = self.run_command("alvarium.files.add", path="secret-link.txt", text="x")
        self.assertEqual(added["payload"]["path"], "secret-link (2).txt")
        self.assertEqual((self.outside / "secret.txt").read_text(), "not for Muse")
        self.assertEqual(sorted(p.name for p in self.outside.iterdir()), ["secret.txt"])

    def test_limits_and_bad_params(self):
        too_big = self.run_command("alvarium.files.add", path="big.txt", text="x" * (1024 * 1024 + 1))
        self.assertFalse(too_big["ok"])
        self.assertFalse(self.run_command("alvarium.files.add", path="both.txt", text="a", data_b64="YQ==")["ok"])
        self.assertFalse(self.run_command("alvarium.files.add", path="none.txt")["ok"])
        self.assertFalse(self.run_command("alvarium.files.add", path="bad.bin", data_b64="not base64!")["ok"])
        self.assertFalse(self.run_command("alvarium.files.add", path="", text="a")["ok"])
        self.assertFalse(self.run_command("alvarium.files.read", path="missing.txt")["ok"])
        self.assertFalse(self.run_command("alvarium.files.read", path="x", offset="0")["ok"])
        self.assertFalse(self.run_command("alvarium.files.read", path="x", offset=True)["ok"])
        # The SDK's own file and shell commands still don't exist here.
        self.assertFalse(handle("file.read", {"path": "/etc/passwd"})["ok"])
        self.assertFalse(handle("system.run", {"command": "true"})["ok"])


if __name__ == "__main__":
    unittest.main()
