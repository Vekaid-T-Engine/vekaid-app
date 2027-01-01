"""Offline checks for the candidate-only NVIDIA pilot. No network or provider secrets."""
import contextlib
import io
import json
import os
from pathlib import Path
import tempfile
import textwrap
import unittest
from unittest.mock import patch, Mock
import urllib.error
import urllib.request

WORKFLOW = (Path(__file__).resolve().parents[1] / ".github/workflows/nvidia-briefing-pilot.yml").read_text(encoding="utf-8")
SCRIPT = textwrap.dedent(WORKFLOW.split("python3 - <<'PY'\n", 1)[1].rsplit("\n          PY", 1)[0])


class NvidiaPilotTests(unittest.TestCase):
    def test_manual_fail_closed_first_attempt(self):
        trigger = WORKFLOW.split("on:\n", 1)[1].split("permissions:", 1)[0]
        self.assertIn("workflow_dispatch:", trigger)
        self.assertNotIn("push:", trigger)
        self.assertNotIn("schedule:", trigger)
        self.assertIn("default: false", trigger)
        gate = next(line for line in WORKFLOW.splitlines() if line.strip().startswith("if:"))
        for condition in ("github.event_name == 'workflow_dispatch'",
                          "github.ref == 'refs/heads/main'", "github.run_attempt == '1'",
                          "inputs.confirm_no_charge == true",
                          "vars.VEKAID_NVIDIA_ZERO_COST_VERIFIED == 'true'"):
            self.assertIn(condition, gate)

    def invoke(self, summary="Short public summary", key="fake-test-key",
               error=None):
        public = {"title": "Public test", "source": "Fixture", "date": "2026-12-26",
                  "summary": summary, "url": "https://example.invalid/advisory"}
        remote_response = {"choices": [{"message": {"content": "Candidate only"}}],
                           "usage": {"total_tokens": 10}}
        download = Mock(return_value=io.BytesIO(json.dumps({"items": [public]}).encode()))
        opener = Mock()
        if error is not None:
            opener.open.side_effect = error
        else:
            opener.open.return_value = io.BytesIO(json.dumps(remote_response).encode())
        namespace = {}
        with tempfile.TemporaryDirectory() as tmp:
            report = Path(tmp) / "summary.txt"
            with patch.dict(os.environ, {"NVIDIA_API_KEY": key, "GITHUB_STEP_SUMMARY": str(report)}, clear=True), \
                 patch("urllib.request.urlopen", download), \
                 patch("urllib.request.build_opener", return_value=opener) as factory, \
                 contextlib.redirect_stdout(io.StringIO()):
                reason = None
                try:
                    exec(compile(SCRIPT, "<pilot>", "exec"), namespace)
                except SystemExit as exc:
                    reason = str(exc)
                result = report.read_text() if report.exists() else ""
        return reason, download, opener, factory, result, namespace

    def test_missing_key_and_oversized_input_do_not_call_model(self):
        reason, download, opener, _, _, _ = self.invoke(key="")
        self.assertIn("missing", reason)
        download.assert_not_called()
        opener.open.assert_not_called()
        reason, _, opener, _, _, _ = self.invoke(summary="x" * 17000)
        self.assertIn("16 KiB", reason)
        opener.open.assert_not_called()

    def test_single_candidate_request_is_bounded_and_redirects_refused(self):
        reason, _, opener, factory, report, namespace = self.invoke()
        self.assertIsNone(reason)
        opener.open.assert_called_once()
        factory.assert_called_once()
        request = opener.open.call_args.args[0]
        self.assertEqual(request.get_method(), "POST")
        self.assertEqual(request.full_url, "https://integrate.api.nvidia.com/v1/chat/completions")
        self.assertLessEqual(len(request.data), 16384)
        self.assertEqual(json.loads(request.data)["max_tokens"], 2048)
        self.assertIsNone(namespace["NoRedirect"]().redirect_request(None, None, 302, "", {}, "https://example.invalid"))
        self.assertIn("candidate only, not published", report)
        self.assertNotIn("fake-test-key", report)

    def test_provider_error_is_not_retried(self):
        error = urllib.error.HTTPError("https://example.invalid", 429, "rate limited", {}, None)
        reason, _, opener, _, report, _ = self.invoke(error=error)
        self.assertEqual(reason, "HTTP failure: 429")
        opener.open.assert_called_once()
        self.assertEqual(report, "")


if __name__ == "__main__":
    unittest.main()
