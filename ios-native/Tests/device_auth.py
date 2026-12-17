"""Patch only the unsigned device bundle after a reviewed, manual dispatch."""
import os
import plistlib
import re
import sys
from pathlib import Path
from zipfile import ZipFile

KEY = "VEKAIDFirebaseWebAPIKey"
CLIENT = "VEKAIDGoogleClientID"
TYPES = "CFBundleURLTypes"
SCHEMES = "CFBundleURLSchemes"
ARCHIVE = "Payload/VEKAID.app/Info.plist"


def configure(info, env):
    key = env.get("VEKAID_FIREBASE_API_KEY", "")
    client = env.get("VEKAID_GOOGLE_CLIENT_ID", "")
    if not re.fullmatch(r"AIza[A-Za-z0-9_-]{35}", key):
        raise ValueError("Invalid Firebase setting")
    if not re.fullmatch(r"[0-9]+-[a-zA-Z0-9-]+\.apps\.googleusercontent\.com", client):
        raise ValueError("Invalid iOS client")
    if info.get("CFBundleIdentifier") != "com.vekaid.app" or info.get("DTPlatformName") != "iphoneos":
        raise ValueError("Unexpected target")
    scheme = ".".join(reversed(client.split(".")))
    types = info.get(TYPES, [])
    if KEY in info or CLIENT in info or any(scheme in row.get(SCHEMES, []) for row in types):
        raise ValueError("Unexpected existing configuration")
    return {**info, KEY: key, CLIENT: client,
            TYPES: [*types, {"CFBundleTypeRole": "Editor", SCHEMES: [scheme]}]}


def verify(archive, expected):
    with ZipFile(archive) as ipa:
        if ipa.namelist().count(ARCHIVE) != 1 or plistlib.loads(ipa.read(ARCHIVE)) != expected:
            raise ValueError("Packaged settings differ")


if __name__ == "__main__":
    try:
        operation, path = sys.argv[1:]
        path = Path(path)
        if operation == "inject":
            values = configure(plistlib.loads(path.read_bytes()), os.environ)
            path.write_bytes(plistlib.dumps(values, fmt=plistlib.FMT_BINARY))
        elif operation == "ordinary":
            with ZipFile(path) as ipa:
                fields = plistlib.loads(ipa.read(ARCHIVE))
                if KEY in fields or CLIENT in fields:
                    raise ValueError("Unexpected client configuration")
        elif operation == "verify":
            # Use the exact validated bundle prior to packaging, without secrets in this step.
            original = Path("device-build/Build/Products/Release-iphoneos/VEKAID.app/Info.plist")
            expected = plistlib.loads(original.read_bytes())
            if not expected.get(KEY) or not expected.get(CLIENT):
                raise ValueError("Missing configuration")
            verify(path, expected)
        else:
            raise ValueError("Unknown operation")
    except Exception:
        sys.exit("Device authentication configuration rejected.")
