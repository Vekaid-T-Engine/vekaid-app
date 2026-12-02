"""VEKAID read-only snapshot bridge. Loopback only; HTTPS via private proxy.
No provider credentials, shell commands, public upload, or dependency installs.
"""
import argparse
import hmac
import hashlib
import threading
import time
import re
import json
import math
import os
import secrets
from datetime import datetime, timezone, timedelta
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ORIGIN = "https://vekaid-t-engine.github.io"
LIMIT = 65536
PROVIDERS = {"claude", "codex", "chatgpt-images", "ollama", "wangp"}
STATES = {"unknown", "process-present", "process-absent", "limited", "available", "busy"}
METRICS = {"cpu_percent": 100, "ram_percent": 100, "gpu_percent": 100,
           "gpu_temperature_c": 150, "vram_percent": 100, "storage_percent": 100}

def timestamp(value):
    if not isinstance(value, str):
        raise ValueError("timestamp")
    parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if parsed.tzinfo is None:
        raise ValueError("timezone")
    return parsed.astimezone(timezone.utc)

def number(value, upper):
    return type(value) in (int, float) and 0 <= value <= upper and math.isfinite(value)

def unique(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate key")
        result[key] = value
    return result

def snapshot(path):
    with path.open("rb") as f:
        raw = f.read(LIMIT + 1)
    if len(raw) > LIMIT:
        raise ValueError("size")
    data = json.loads(raw, object_pairs_hook=unique)
    if not isinstance(data, dict) or data.get("format") != "vekaid.live.v1":
        raise ValueError("format")
    observed = timestamp(data.get("observed_at"))
    if observed > datetime.now(timezone.utc) + timedelta(seconds=60):
        raise ValueError("future observation")
    rows = data.get("providers")
    if not isinstance(rows, list) or len(rows) > 5:
        raise ValueError("providers")
    seen, output = set(), []
    for row in rows:
        if not isinstance(row, dict) or row.get("id") not in PROVIDERS or row.get("state") not in STATES or row["id"] in seen:
            raise ValueError("provider")
        seen.add(row["id"])
        q = row.get("used_percent")
        if q is not None and not number(q, 100):
            raise ValueError("percentage")
        reset = row.get("reset_at")
        try:
            reset = timestamp(reset).isoformat() if reset is not None else None
        except (ValueError, TypeError, OverflowError):
            reset = None
        output.append(dict(id=row["id"], state=row["state"], used_percent=q, reset_at=reset))
    hardware = data.get("hardware")
    hardware = hardware if isinstance(hardware, dict) else {}
    normalized = {k: hardware[k] for k, limit in METRICS.items()
                  if k in hardware and number(hardware[k], limit)}
    for key, part, total, invert in (
        ("vram_percent", "vram_used_mib", "vram_total_mib", False),
        ("storage_percent", "storage_free_bytes", "storage_total_bytes", True),
    ):
        a, b = hardware.get(part), hardware.get(total)
        if number(b, 2**53-1) and b > 0 and number(a, b):
            normalized[key] = round(100 * (1 - a/b if invert else a/b), 1)
    return dict(format="vekaid.live.v1", observed_at=observed.isoformat(),
                providers=output, hardware=normalized)

class Pairing:
    """Single-use local invitations; read-only device credentials, hashed on disk."""
    def __init__(self, directory):
        self.directory = directory
        self.lock = threading.Lock()
        self.invitation = directory / "device-invite.json"
        self.devices = directory / "device-credentials.json"

    @staticmethod
    def digest(value):
        return hashlib.sha256(value.encode("ascii")).hexdigest()

    def records(self):
        try:
            rows = json.loads(self.devices.read_text(encoding="utf-8-sig"))
            return {k:v for k,v in rows.items() if isinstance(v,(int,float)) and v > time.time()}
        except (OSError, ValueError, TypeError, AttributeError):
            return {}

    def valid(self, value):
        if not re.fullmatch(r"[A-Za-z0-9_-]{43}", value):
            return False
        with self.lock:
            return self.digest(value) in self.records()

    def exchange(self, code):
        if not isinstance(code,str) or not re.fullmatch(r"[A-Za-z0-9_-]{43}",code):
            return None
        with self.lock:
            try:
                invitation = json.loads(self.invitation.read_text(encoding="utf-8-sig"))
                expires = invitation["expires"]
                if not isinstance(expires,(int,float)) or not time.time() < expires <= time.time()+600:
                    return None
                if not hmac.compare_digest(self.digest(code), invitation["digest"]):
                    return None
                records = self.records()
                if len(records) >= 8:
                    return None
                self.invitation.unlink()
                credential = secrets.token_urlsafe(32)
                records[self.digest(credential)] = int(time.time()) + 30*86400
                tmp = self.devices.with_suffix(".tmp")
                tmp.write_text(json.dumps(records),encoding="utf-8")
                os.replace(tmp,self.devices)
                return credential
            except (OSError, ValueError, TypeError, KeyError):
                return None

def make_handler(path, token):
    pairing = Pairing(path.parent)
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass  # Never log credentials or requests.
        def reply(self, code, data=None, preflight=False):
            payload = b"" if data is None else json.dumps(data, allow_nan=False).encode("utf-8")
            self.send_response(code)
            self.send_header("Cache-Control", "no-store")
            self.send_header("X-Content-Type-Options", "nosniff")
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(payload)))
            self.send_header("Vary", "Origin, Access-Control-Request-Method, Access-Control-Request-Headers, Access-Control-Request-Private-Network" if self.command == "OPTIONS" else "Origin")
            if self.headers.get("Origin") == ORIGIN:
                self.send_header("Access-Control-Allow-Origin", ORIGIN)
                if preflight:
                    self.send_header("Access-Control-Allow-Methods", "GET, POST")
                    self.send_header("Access-Control-Allow-Headers", "Authorization, Content-Type")
                    if self.headers.get("Access-Control-Request-Private-Network") == "true":
                        self.send_header("Access-Control-Allow-Private-Network", "true")
            self.end_headers()
            if payload:
                self.wfile.write(payload)
        def do_OPTIONS(self):
            if self.headers.get("Origin") != ORIGIN or (self.path, self.headers.get("Access-Control-Request-Method")) not in (("/v1/snapshot","GET"),("/v1/pair","POST")):
                return self.reply(403)
            headers = self.headers.get("Access-Control-Request-Headers", "")
            requested = {name.strip().lower() for name in headers.split(",") if name.strip()}
            if requested - ({"authorization"} if self.path == "/v1/snapshot" else {"content-type"}):
                return self.reply(403)
            self.reply(204, preflight=True)
        def do_GET(self):
            if self.path != "/v1/snapshot":
                return self.reply(404)
            if self.headers.get("Origin") not in (None, ORIGIN):
                return self.reply(403)
            credentials = self.headers.get_all("Authorization", [])
            if len(credentials) != 1:
                return self.reply(401)
            supplied = credentials[0].encode("utf-8")
            if not hmac.compare_digest(supplied, ("Bearer " + token).encode("ascii")) and not (credentials[0].startswith("Bearer ") and pairing.valid(credentials[0][7:])):
                return self.reply(401)
            try:
                report = snapshot(path)
            except (OSError, ValueError, TypeError, OverflowError):
                return self.reply(503)
            self.reply(200, report)
        def do_POST(self):
            if self.path != "/v1/pair":
                return self.reply(405)
            if self.headers.get("Origin") != ORIGIN:
                return self.reply(403)
            try:
                size = int(self.headers.get("Content-Length","0"))
                if not 0 < size <= 256 or self.headers.get("Content-Type","").split(";")[0] != "application/json":
                    return self.reply(400)
                self.connection.settimeout(5)
                data = json.loads(self.rfile.read(size))
                credential = pairing.exchange(data.get("code")) if isinstance(data,dict) else None
            except (ValueError, OSError):
                return self.reply(400)
            if not credential:
                return self.reply(401)
            self.reply(200, {"credential":credential})
    return Handler

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--snapshot", type=Path, required=True)
    parser.add_argument("--port", type=int, default=8765)
    args = parser.parse_args()
    token = os.environ.get("VEKAID_BRIDGE_TOKEN") or secrets.token_urlsafe(32)
    if not token.isascii() or not 32 <= len(token) <= 256 or not all(c.isalnum() or c in "_-" for c in token):
        parser.error("Use an ASCII base64url token of at least 32 characters.")
    server = ThreadingHTTPServer(("127.0.0.1", args.port), make_handler(args.snapshot, token))
    print("VEKAID bridge listening on loopback only. Keep the pairing token private.", flush=True)
    if "VEKAID_BRIDGE_TOKEN" not in os.environ:
        print("Session pairing token:", token, flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()

if __name__ == "__main__":
    main()
