import importlib.util
import pathlib
import unittest

spec = importlib.util.spec_from_file_location("check_signin", pathlib.Path(__file__).with_name("check-app-store-signin.py"))
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class SignInPolicyTests(unittest.TestCase):
    def test_guest_and_email_only_dont_require_apple(self):
        self.assertEqual(module.problems({}, {}), [])
        self.assertEqual(module.problems({"VEKAIDFirebaseWebAPIKey": "fixture"}, {}), [])

    def test_third_party_requires_enabled_and_entitled_apple(self):
        entitlement = {"com.apple.developer.applesignin": ["Default"]}
        for provider in ("VEKAIDGoogleClientID", "VEKAIDGitHubOAuthClientID"):
            self.assertTrue(module.problems({provider: "fixture"}, entitlement))
            self.assertTrue(module.problems({provider: "fixture", "VEKAIDSignInWithAppleEnabled": True}, {}))
            self.assertTrue(module.problems({provider: "fixture", "VEKAIDSignInWithAppleEnabled": "true"}, entitlement))
            self.assertEqual(module.problems({provider: "fixture", "VEKAIDSignInWithAppleEnabled": True}, entitlement), [])

    def test_apple_enabled_without_entitlement_is_blocked(self):
        self.assertTrue(module.problems({"VEKAIDSignInWithAppleEnabled": True}, {}))
        self.assertTrue(module.problems({"VEKAIDSignInWithAppleEnabled": True},
                                        {"com.apple.developer.applesignin": "Default"}))


if __name__ == "__main__":
    unittest.main()
