"""Offline repeatable checks for first native design-system resources."""
import json
import re
import struct
from pathlib import Path

ios = Path(__file__).resolve().parents[1]
repo = ios.parent
native = ios / "Sources/VEKAIDNative"
icon = ios / "App/Assets.xcassets/AppIcon.appiconset"
field = native / "Assets.xcassets/Atmosphere.imageset"

for catalog in (icon, field):
    for entries in (catalog / "Contents.json", catalog.parent / "Contents.json"):
        assert json.loads(entries.read_text())["info"]["version"] == 1

assert json.loads((icon / "Contents.json").read_text())["images"] == [
    {"filename": "AppIcon.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}
]
data = (icon / "AppIcon.png").read_bytes()
assert data == (repo / "assets/icon-master.png").read_bytes()
assert data[:8] == b"\x89PNG\r\n\x1a\n" and data[12:16] == b"IHDR"
assert struct.unpack(">IIBB", data[16:26]) == (1024, 1024, 8, 2)
assert (field / "Atmosphere.jpg").read_bytes() == (repo / "assets/v20-field.jpg").read_bytes()
assert json.loads((field / "Contents.json").read_text())["images"][0]["filename"] == "Atmosphere.jpg"
assert '.process("Assets.xcassets")' in (ios / "Package.swift").read_text()
project = (ios / "project.yml").read_text()
assert re.search(r"^\s*PRODUCT_BUNDLE_IDENTIFIER: com\.vekaid\.app$", project, re.M)
assert re.search(r"^\s*ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon$", project, re.M)
design = (native / "VEKAIDDesign.swift").read_text()
assert all(f"side * {n} / 160" in design for n in (34, 80, 126, 128))
assert all(key in design for key in ("accessibilityReduceMotion", "accessibilityReduceTransparency", "colorSchemeContrast"))
assert ".frame(minWidth: 48, minHeight: 48)" in design and ".accessibilityHidden(true)" in design
assert "import WebKit" not in design
print("PASS: official icon and depth texture, target wiring, V geometry, and static accessibility checks")
