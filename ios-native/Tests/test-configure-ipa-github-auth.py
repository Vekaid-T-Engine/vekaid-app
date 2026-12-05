import os
import plistlib
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from zipfile import ZipFile

SCRIPT = Path(__file__).with_name("configure-ipa-github-auth.py")
ID = "Ov23liTestIntegration000"
KEY = "VEKAIDGitHubOAuthClientID"

class GitHubOAuthPackaging(unittest.TestCase):
    def setUp(self):
        workspace = tempfile.TemporaryDirectory()
        self.addCleanup(workspace.cleanup)
        self.root = Path(workspace.name)
        self.script = self.root / "Tests" / SCRIPT.name
        self.script.parent.mkdir()
        shutil.copyfile(SCRIPT, self.script)

    def run_check(self, *args, valid=True, client_id="", required=False):
        result = subprocess.run(
            [sys.executable, str(self.script), *map(str, args)], capture_output=True, text=True,
            env={**os.environ, "VEKAID_GITHUB_OAUTH_CLIENT_ID": client_id,
                 "REQUIRE_GITHUB_OAUTH_CLIENT_ID": str(required).lower()}
        )
        self.assertEqual(result.returncode, 0 if valid else 2, result.stderr)
        if client_id:
            self.assertNotIn(client_id, result.stdout + result.stderr)

    def test_preview_optional_but_release_fails_closed_before_compilation(self):
        self.run_check("check")
        self.run_check("check", required=True, valid=False)
        self.run_check("check", required=True, client_id=ID)

    def test_rejects_malformed_identifiers_and_token_shapes_without_echo(self):
        for value in ("ghp_SyntheticCredential0000", "ghoSyntheticCredential0000", "b"*40, "invalid quote 123"):
            with self.subTest(value=value):
                self.run_check("check", client_id=value, valid=False)

    def test_inject_and_verify_roundtrip_preserves_bundle_fields(self):
        with tempfile.TemporaryDirectory() as td:
            plist = Path(td)/"Info.plist"
            ipa = Path(td)/"VEKAID.ipa"
            base = {"CFBundleIdentifier": "com.vekaid.app", "CFBundleDisplayName":"VEKAID", "CFBundleVersion":"42"}
            plist.write_bytes(plistlib.dumps(base))
            self.run_check("inject", plist, client_id=ID, required=True)
            self.assertEqual(plistlib.loads(plist.read_bytes()), {**base, KEY:ID})
            with ZipFile(ipa, "w") as archive:
                archive.write(plist, "Payload/VEKAID.app/Info.plist")
            self.run_check("verify", ipa, client_id=ID, required=True)
            self.run_check("verify", ipa, client_id="UnexpectedID123456", valid=False)
            self.run_check("verify", ipa, valid=False)

    def test_reviewed_app_id_works_without_actions_variable_and_rejects_mismatch(self):
        config = self.root / "Config" / "github-oauth-client-id.txt"
        config.parent.mkdir()
        config.write_text(ID + "\n", encoding="ascii")
        self.run_check("check", required=True)
        self.run_check("check", client_id=ID, required=True)
        self.run_check("check", client_id="UnexpectedID123456", required=True, valid=False)
        config.write_text("invalid id input", encoding="ascii")
        self.run_check("check", required=True, valid=False)

    def test_existing_unexpected_identity_is_never_overwritten(self):
        with tempfile.TemporaryDirectory() as td:
            plist = Path(td)/"Info.plist"
            original = plistlib.dumps({KEY:"ExistingPublicClientID123"})
            plist.write_bytes(original)
            self.run_check("inject", plist, client_id=ID, required=True, valid=False)
            self.assertEqual(plist.read_bytes(), original)

if __name__ == "__main__":
    unittest.main()
