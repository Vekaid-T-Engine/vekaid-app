#!/usr/bin/env python3
"""shared/design/vekaid-tokens.json must hold exactly the palette written in VEKAIDDesign.swift."""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
swift = (ROOT / "ios-native/Sources/VEKAIDNative/VEKAIDDesign.swift").read_text()
dark = swift.split("enum Palette {", 1)[1].split("}", 1)[0]
palette = {name: "#" + value.upper() for name, value in re.findall(r"static let (\w+) = RGB\(0x([0-9A-Fa-f]{6})\)", dark)}
shared = json.loads((ROOT / "shared/design/vekaid-tokens.json").read_text())["palette"]
if palette != shared:
    sys.exit(f"Token drift between Swift and shared JSON:\n swift={palette}\n json={shared}")
print(f"PASS: {len(shared)} tokens identical in Swift and shared/design/vekaid-tokens.json")
