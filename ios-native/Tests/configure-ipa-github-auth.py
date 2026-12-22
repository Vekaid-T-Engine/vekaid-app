#!/usr/bin/env python3
"""Inject and verify the project-owned public OAuth App client ID. Never supply a secret."""
import argparse
import os
import plistlib
import re
import sys
import tempfile
from pathlib import Path
from zipfile import BadZipFile, ZipFile

KEY = "VEKAIDGitHubOAuthClientID"
ENV_KEY = "VEKAID_GITHUB_OAUTH_CLIENT_ID"
REQUIRED_KEY = "REQUIRE_GITHUB_OAUTH_CLIENT_ID"
ARCHIVE_PLIST = "Payload/VEKAID.app/Info.plist"


def config(env):
    # The checked-in value is the public client identifier of VEKAID's project-owned OAuth app.
    # An Actions variable may be provided for release reproducibility but cannot silently select a different app.
    configured_file = Path(__file__).resolve().parents[1] / "Config" / "github-oauth-client-id.txt"
    source_id = configured_file.read_text(encoding="ascii").strip() if configured_file.is_file() else ""
    override = env.get(ENV_KEY, "")
    if source_id and override and source_id != override:
        raise ValueError("The Actions variable differs from the reviewed project OAuth App.")
    raw = source_id or override
    required = env.get(REQUIRED_KEY, "false")
    if required not in ("true", "false"):
        raise ValueError("Invalid OAuth requirement flag.")
    if not raw:
        if required == "true":
            raise ValueError("Release requires a project-owned GitHub OAuth Client ID.")
        return None
    if not re.fullmatch(r"[A-Za-z0-9]{12,80}", raw):
        raise ValueError("GitHub OAuth Client ID has an invalid public identifier format.")
    if (raw.lower().startswith(("ghp", "gho", "ghu", "ghs", "ghr", "githubpat"))
            or re.fullmatch(r"[a-fA-F0-9]{40}", raw)):
        raise ValueError("Expected a public Client ID rather than a GitHub access token.")
    return raw


def patch(path, client_id):
    values = plistlib.loads(path.read_bytes())
    # Do not silently ship an unexpected ID added by another build input.
    if KEY in values and values[KEY] != client_id:
        raise ValueError("Built app contains an unexpected GitHub OAuth setting.")
    if client_id is None:
        return
    values[KEY] = client_id
    # Windows requires the temporary handle to be closed before atomic replacement.
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as out:
        pending = Path(out.name)
    try:
        pending.write_bytes(plistlib.dumps(values, fmt=plistlib.FMT_BINARY))
        os.chmod(pending, path.stat().st_mode & 0o777)
        pending.replace(path)
    finally:
        pending.unlink(missing_ok=True)


def verify(path, client_id):
    with ZipFile(path) as ipa:
        if ipa.namelist().count(ARCHIVE_PLIST) != 1:
            raise ValueError("Expected exactly one packaged VEKAID Info.plist.")
        fields = plistlib.loads(ipa.read(ARCHIVE_PLIST))
    if (client_id is None and KEY in fields) or (client_id is not None and fields.get(KEY) != client_id):
        raise ValueError("Packaged GitHub OAuth setting does not match the reviewed input.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("operation", choices=("check", "inject", "verify"))
    parser.add_argument("path", nargs="?", type=Path)
    args = parser.parse_args()
    if (args.path is None) != (args.operation == "check"):
        parser.error("Provide a path only for inject or verify.")
    try:
        client_id = config(os.environ)
        if args.operation == "inject":
            patch(args.path, client_id)
        if args.operation == "verify":
            verify(args.path, client_id)
    except (ValueError, KeyError, OSError, BadZipFile):
        # Do not output submitted values or raw plist, even on failure.
        print("GitHub OAuth configuration check failed. A release needs a valid project-owned public OAuth Client ID.", file=sys.stderr)
        return 2
    print("GitHub identity configuration: " + ("public ID present" if client_id else "not configured (preview only)"))
    return 0


if __name__ == "__main__":
    sys.exit(main())
