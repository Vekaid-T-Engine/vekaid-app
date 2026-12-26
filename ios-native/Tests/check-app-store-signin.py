#!/usr/bin/env python3
"""App Store only: inspect a genuinely signed app, without reading or printing credentials."""
import argparse
import pathlib
import plistlib
import subprocess
import sys


def problems(info, entitlements):
    """Conservative VEKAID primary-account policy, not an App Review verdict."""
    errors = []
    apple_enabled = info.get("VEKAIDSignInWithAppleEnabled") is True
    apple_modes = entitlements.get("com.apple.developer.applesignin", [])
    apple_entitled = isinstance(apple_modes, list) and "Default" in apple_modes
    # A configured primary provider is enough to require the private alternative.
    # Do not log values or treat an unconfigured provider as a real login.
    third_party = any(bool(info.get(key)) for key in (
        "VEKAIDGoogleClientID", "VEKAIDGitHubOAuthClientID"))
    if apple_enabled and not apple_entitled:
        errors.append("Apple is enabled in the bundle but the signed entitlement is missing.")
    if third_party and not (apple_enabled and apple_entitled):
        errors.append("A third-party primary login is configured without enabled, entitled Apple sign-in.")
    return errors


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("app", type=pathlib.Path, help="Signed iOS App Store candidate .app directory")
    args = parser.parse_args()
    app = args.app.resolve()
    try:
        if not app.is_dir() or app.suffix != ".app":
            raise ValueError("Expected a signed .app directory.")
        # Verify the actual signature; don't accept an entitlements file supplied separately.
        subprocess.run(["codesign", "--verify", "--strict", str(app)], check=True, capture_output=True)
        signed = subprocess.run(["codesign", "-d", "--entitlements", ":-", str(app)],
                                check=True, capture_output=True).stdout
        info = plistlib.loads((app / "Info.plist").read_bytes())
        entitlements = plistlib.loads(signed) if signed.strip() else {}
        if not isinstance(info, dict) or not isinstance(entitlements, dict):
            raise ValueError("Unexpected plist shape.")
    except (OSError, ValueError, plistlib.InvalidFileException, subprocess.CalledProcessError):
        print("BLOCKED: cannot verify signed app and entitlement metadata.", file=sys.stderr)
        return 2
    errors = problems(info, entitlements)
    for error in errors:
        print("BLOCKED:", error, file=sys.stderr)
    if errors:
        return 1
    print("PASS: signed configuration policy only; actual login and App Review remain unverified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
