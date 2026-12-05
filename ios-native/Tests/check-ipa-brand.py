"""Fail if an actual packaged iPhone app loses its launch or Home Screen branding."""
import plistlib
import re
import sys
import zipfile

with zipfile.ZipFile(sys.argv[1]) as ipa:
    root = "Payload/VEKAID.app/"
    names = set(ipa.namelist())
    info = plistlib.loads(ipa.read(root + "Info.plist"))
    assert info["CFBundleIdentifier"] == "com.vekaid.app"
    assert info["CFBundleDisplayName"] == "VEKAID"
    version = info.get("CFBundleShortVersionString", "")
    build = info.get("CFBundleVersion", "")
    assert re.fullmatch(r"[0-9]+\.[0-9]+\.[0-9]+", version), "Missing or invalid app version"
    assert re.fullmatch(r"[1-9][0-9]*", build), "Missing or invalid build number"
    if len(sys.argv) > 2:
        assert build == sys.argv[2], "IPA build does not match the release job"
    assert info["UILaunchStoryboardName"] == "LaunchScreen"
    assert any("LaunchScreen.storyboardc/" in path for path in names if path.startswith(root))
    primary = info["CFBundleIcons"]["CFBundlePrimaryIcon"]
    assert primary["CFBundleIconName"] == "AppIcon"
    icon_files = sorted(p.removeprefix(root) for p in names
                        if p.startswith(root) and p.endswith(".png")
                        and any(p.removeprefix(root).startswith(i) for i in primary["CFBundleIconFiles"]))
    assert icon_files, "No actual primary icon PNG in the IPA"
    for name in icon_files:
        assert ipa.read(root + name).startswith(b"\x89PNG\r\n\x1a\n")
    assert len(ipa.read(root + "Assets.car")) > 1000
    print(f"VEKAID · com.vekaid.app · version {version} · build {build}")
    print("Packaged primary icon:", ", ".join(icon_files))
    print("Packaged launch storyboard: LaunchScreen; packaged asset catalog: Assets.car")
