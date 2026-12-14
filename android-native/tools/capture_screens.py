#!/usr/bin/env python3
"""Real screenshots of the debug APK on the CI emulator: no mock, no rendering library.

For each language: set the per-app locale (Android 13+), launch from a clean state, capture the
welcome; then tap "explore" by its text through the accessibility tree and capture Profile.
"""
import subprocess
import sys
import time
import xml.etree.ElementTree as ET
from pathlib import Path

PACKAGE = "com.vekaid.app"
OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "screens")
OUT.mkdir(parents=True, exist_ok=True)
STRINGS = Path(__file__).resolve().parents[1] / "app/src/main/res"


def adb(*args, capture=False):
    result = subprocess.run(["adb", *args], check=True, capture_output=True)
    return result.stdout if capture else None


def text(folder, key):
    root = ET.parse(STRINGS / folder / "strings.xml").getroot()
    return next(e.text for e in root if e.get("name") == key).replace("\\'", "'")


def shot(name):
    time.sleep(2.5)
    (OUT / f"{name}.png").write_bytes(adb("exec-out", "screencap", "-p", capture=True))


def tap(label):
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
    tree = ET.fromstring(adb("exec-out", "cat", "/sdcard/ui.xml", capture=True))
    for node in tree.iter("node"):
        if node.get("text") == label or node.get("content-desc") == label:
            left, top, right, bottom = map(int, node.get("bounds").replace("][", ",").strip("[]").split(","))
            adb("shell", "input", "tap", str((left + right) // 2), str((top + bottom) // 2))
            return
    sys.exit(f"Not found on screen: {label}")


for locale, folder in [("fr", "values"), ("ar", "values-ar"), ("zh-Hans", "values-b+zh+Hans")]:
    adb("shell", "pm", "clear", PACKAGE)
    adb("shell", "cmd", "locale", "set-app-locales", PACKAGE, "--locales", locale)
    adb("shell", "am", "start", "-W", "-n", f"{PACKAGE}/.MainActivity")
    shot(f"android-welcome-{locale}")
    tap(text(folder, "onboarding_explore"))
    tap(text(folder, "dock_you"))
    shot(f"android-profile-{locale}")
print("captured", sorted(p.name for p in OUT.glob("*.png")))
