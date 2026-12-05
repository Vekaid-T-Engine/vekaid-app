import importlib.util
import json
from pathlib import Path
import struct
import tempfile
import unittest
import zlib

SCRIPT = Path(__file__).resolve().parents[1] / "export-simulator-evidence.py"
SPEC = importlib.util.spec_from_file_location("evidence", SCRIPT)
evidence = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(evidence)


def chunk(kind, raw):
    return struct.pack(">I", len(raw)) + kind + raw + struct.pack(">I", zlib.crc32(kind + raw))


def png():
    return (evidence.PNG + chunk(b"IHDR", struct.pack(">IIBBBBB", 320, 480, 8, 0, 0, 0, 0))
            + chunk(b"IDAT", zlib.compress(bytes(321 * 480))) + chunk(b"IEND", b""))


def record(name, file, failure=False):
    return dict(suggestedHumanReadableName=name, exportedFileName=file,
                isAssociatedWithFailure=failure)


class SimulatorEvidenceTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.png = png()
        (self.root / "public.png").write_bytes(self.png)
        (self.root / "alternate.png").write_bytes(self.png)

    def inputs(self, records):
        (self.root / "manifest.json").write_text(json.dumps([{"attachments": records}]))
        return evidence.curated_images(self.root)

    def test_curated_apple_manifest_and_exact_bytes(self):
        images = self.inputs([record("01-Accueil_0_A21.png", "public.png"),
                              record("SecurityCenter-SimplifiedChinese", "alternate.png")])
        self.assertEqual(set(images), {"01-Accueil", "SecurityCenter-SimplifiedChinese"})
        self.assertEqual(images["01-Accueil"], (self.png, 320, 480))

    def test_unknown_failed_parent_path_and_symlink_are_excluded(self):
        (self.root / "external.png").symlink_to(self.root / "public.png")
        images = self.inputs([record("Account-profile-not-approved", "public.png"),
                              record("01-Accueil", "public.png", failure=True),
                              record("02-Travail", "../public.png"),
                              record("03-Academie", "external.png")])
        self.assertEqual(images, {})

    def test_bad_crc_truncation_and_duplicate_label_fail_closed(self):
        (self.root / "bad.png").write_bytes(self.png[:-6])
        self.assertEqual(self.inputs([record("01-Accueil", "public.png"),
                                      record("01-Accueil_1.png", "alternate.png"),
                                      record("02-Travail", "bad.png")]), {})
        altered = bytearray(self.png)
        altered[21] ^= 1
        with self.assertRaises(ValueError):
            evidence.dimensions(bytes(altered))


if __name__ == "__main__":
    unittest.main()
