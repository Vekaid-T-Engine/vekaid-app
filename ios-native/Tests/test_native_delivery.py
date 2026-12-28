import io
import plistlib
import signal
import subprocess
import unittest
from unittest.mock import Mock
from zipfile import ZipFile

import device_auth as auth
from record_launch import stop


class RecorderTests(unittest.TestCase):
    def test_wait_for_finalization(self):
        process = Mock()
        process.poll.return_value = None
        process.wait.return_value = 0
        stop(process)
        process.send_signal.assert_called_once_with(signal.SIGINT)
        process.wait.assert_called_once_with(timeout=60)
        process.kill.assert_not_called()

    def test_timeout_remains_a_failure(self):
        process = Mock()
        process.poll.return_value = None
        process.wait.side_effect = [subprocess.TimeoutExpired("simctl", 60), -9]
        with self.assertRaises(subprocess.TimeoutExpired):
            stop(process)
        process.kill.assert_called_once()

    def test_no_early_exit(self):
        with self.assertRaises(RuntimeError):
            stop(Mock())


class DeviceAuthTests(unittest.TestCase):
    def setUp(self):
        self.info = {"CFBundleIdentifier": "com.vekaid.app", "DTPlatformName": "iphoneos",
                     auth.TYPES: [{auth.SCHEMES: ["existing"]}]}
        self.env = {"VEKAID_FIREBASE_API_KEY": "AIza" + "0" * 35,
                    "VEKAID_GOOGLE_CLIENT_ID": "123-example.apps.googleusercontent.com"}

    def test_preserves_other_schemes_and_checks_packaged_plist(self):
        output = auth.configure(self.info, self.env)
        self.assertEqual(output[auth.TYPES][0], self.info[auth.TYPES][0])
        self.assertEqual(output[auth.TYPES][1][auth.SCHEMES], ["com.googleusercontent.apps.123-example"])
        self.assertEqual(output[auth.KEY], self.env["VEKAID_FIREBASE_API_KEY"])
        self.assertEqual(output[auth.CLIENT], self.env["VEKAID_GOOGLE_CLIENT_ID"])
        archive = io.BytesIO()
        with ZipFile(archive, "w") as ipa:
            ipa.writestr(auth.ARCHIVE, plistlib.dumps(output, fmt=plistlib.FMT_BINARY))
        auth.verify(archive, output)
        with self.assertRaises(ValueError):
            auth.verify(archive, self.info)

    def test_no_unreviewed_overrides_or_invalid_inputs(self):
        for key in self.env:
            for bad in ["", "invalid", self.env[key] + "\n"]:
                with self.assertRaises(ValueError):
                    auth.configure(self.info, {**self.env, key: bad})
        for override in [{"DTPlatformName": "iphonesimulator"}, {"CFBundleIdentifier": "wrong"},
                         {auth.CLIENT: "foreign"}, {auth.KEY: "foreign"}]:
            with self.assertRaises(ValueError):
                auth.configure({**self.info, **override}, self.env)
