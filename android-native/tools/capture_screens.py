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


def screen_size():
    size = adb("shell", "wm", "size", capture=True).decode().strip().split()[-1]
    width, height = size.split("x")
    return int(width), int(height)


def find(label):
    adb("shell", "uiautomator", "dump", "/sdcard/ui.xml")
    tree = ET.fromstring(adb("exec-out", "cat", "/sdcard/ui.xml", capture=True))
    for node in tree.iter("node"):
        if node.get("text") == label or node.get("content-desc") == label:
            return map(int, node.get("bounds").replace("][", ",").strip("[]").split(","))
    return None


def tap(label):
    # The accessibility tree only lists what is on screen: scroll down, as a person would,
    # until the control is visible (run 49198080397: "explore" sits below the fold).
    for _ in range(4):
        bounds = find(label)
        if bounds:
            left, top, right, bottom = bounds
            adb("shell", "input", "tap", str((left + right) // 2), str((top + bottom) // 2))
            return
        width, height = screen_size()
        adb("shell", "input", "swipe", str(width // 2), str(height * 7 // 10), str(width // 2), str(height * 3 // 10), "300")
        time.sleep(1)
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
