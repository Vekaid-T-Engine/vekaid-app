"""Verify packaged iPhone branding, owner-data exclusion and the privacy manifest."""
import plistlib
import re
import sys
import zipfile


def check_privacy_manifest(ipa, root):
    path = root + "PrivacyInfo.xcprivacy"
    candidates = [e for e in ipa.infolist() if e.filename == path]
    if len(candidates) != 1 or candidates[0].file_size > 256 * 1024:
        raise ValueError("Missing, duplicate or oversized app PrivacyInfo.xcprivacy")
    manifest = plistlib.loads(ipa.read(candidates[0]))
    if (not isinstance(manifest, dict)
            or type(manifest.get("NSPrivacyTracking")) is not bool
            or any(not isinstance(manifest.get(key), list) for key in (
                "NSPrivacyTrackingDomains", "NSPrivacyCollectedDataTypes",
                "NSPrivacyAccessedAPITypes"))):
        raise ValueError("Invalid app privacy manifest structure")
    reasons_by_api = {}
    for entry in manifest["NSPrivacyAccessedAPITypes"]:
        api = entry.get("NSPrivacyAccessedAPIType") if isinstance(entry, dict) else None
        reasons = entry.get("NSPrivacyAccessedAPITypeReasons") if isinstance(entry, dict) else None
        if (not isinstance(api, str) or not api.startswith("NSPrivacyAccessedAPICategory")
                or api in reasons_by_api or not isinstance(reasons, list) or not reasons
                or any(not isinstance(reason, str) or not re.fullmatch(r"[A-Z0-9]{4}\.[0-9]+", reason)
                       for reason in reasons)):
            raise ValueError("Invalid or duplicate privacy API category or reason")
        reasons_by_api[api] = reasons
    # Packaging regression gate only; does not establish privacy compliance.
    for category, reason in (("UserDefaults", "CA92.1"), ("SystemBootTime", "35F9.1"),
                             ("FileTimestamp", "C617.1")):
        if reason not in reasons_by_api.get("NSPrivacyAccessedAPICategory" + category, []):
            raise ValueError(f"Missing VEKAID privacy reason: {category} {reason}")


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
    # Owner decision of 7 December 2026: the commercial app carries no owner-space data.
    internal = sorted(p for p in names if p.startswith(root) and (
        "VEKAIDInternalResources" in p
        or p.rsplit("/", 1)[-1] in {"ecosystem-web-baseline.json", "work-board-web.json", "playbook-public.json"}))
    assert not internal, "Internal resources in the commercial IPA: " + ", ".join(internal)
    check_privacy_manifest(ipa, root)
    print(f"VEKAID · com.vekaid.app · version {version} · build {build}")
    print("Packaged primary icon:", ", ".join(icon_files))
    print("Packaged launch storyboard: LaunchScreen; packaged asset catalog: Assets.car")
    print("No owner-space resource in the commercial IPA")
    print("Packaged privacy manifest: present with expected Required Reason API declarations")
