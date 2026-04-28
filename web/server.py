#!/usr/bin/env python3
"""Small local web control surface for the openMHA wrapper.

The server intentionally exposes only coarse, allow-listed operations. It is
designed to run on a trusted Raspberry Pi LAN during prototype testing.
"""

from __future__ import annotations

import argparse
import json
import mimetypes
import os
import subprocess
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse


REPO_ROOT = Path(__file__).resolve().parents[1]
WEB_ROOT = Path(__file__).resolve().parent / "static"
DEFAULT_PROFILE = "raspberry-pi"
SAFE_PROFILE_CHARS = set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_.")
FREQUENCIES = [250, 500, 1000, 2000, 4000, 8000]

MHA_MODE_COMMANDS = {
    "muted": "mha.transducers.mhachain.altplugs.select = (none)",
    "compression": "mha.transducers.mhachain.altplugs.select = dynamiccompression",
    "identity": "mha.transducers.mhachain.altplugs.select = identity",
}

MHA_QUERY_COMMANDS = {
    "mode": "mha.transducers.mhachain.altplugs.select?val",
    "gain_table": "mha.transducers.mhachain.altplugs.dynamiccompression.mhachain.dc.gtdata?val",
}


def runtime_state_dir() -> Path:
    path = REPO_ROOT / "runtime" / "state"
    path.mkdir(parents=True, exist_ok=True)
    return path


def validate_profile(profile: str) -> str:
    if not profile or any(char not in SAFE_PROFILE_CHARS for char in profile):
        raise ValueError("invalid profile name")
    profile_path = REPO_ROOT / "profiles" / f"{profile}.env"
    if not profile_path.exists():
        raise ValueError(f"profile not found: {profile}")
    return profile


def run_script(script: str, profile: str, *args: str) -> dict:
    validate_profile(profile)
    command = [str(REPO_ROOT / "scripts" / script), profile, *args]
    result = subprocess.run(
        command,
        cwd=REPO_ROOT,
        text=True,
        capture_output=True,
        timeout=12,
        check=False,
    )
    return {
        "ok": result.returncode == 0,
        "code": result.returncode,
        "stdout": result.stdout.strip(),
        "stderr": result.stderr.strip(),
    }


def parse_status(stdout: str) -> dict:
    parsed: dict[str, str] = {}
    for line in stdout.splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            parsed[key.strip()] = value.strip()
    return parsed


def save_json(name: str, payload: dict) -> Path:
    state_dir = runtime_state_dir()
    target = state_dir / name
    tmp = target.with_suffix(f"{target.suffix}.tmp")
    tmp.write_text(json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    tmp.replace(target)
    return target


def load_json(name: str, default: dict) -> dict:
    path = runtime_state_dir() / name
    if not path.exists():
        return default
    try:
        return json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return default


def normalize_audiogram(payload: dict) -> dict:
    ears = payload.get("ears", {})
    normalized = {
        "frequencies_hz": FREQUENCIES,
        "ears": {"left": {}, "right": {}},
        "notes": str(payload.get("notes", ""))[:2000],
        "updated_at": datetime.now(timezone.utc).isoformat(),
    }
    for ear in ("left", "right"):
        values = ears.get(ear, {})
        for freq in FREQUENCIES:
            raw = values.get(str(freq), values.get(freq, ""))
            if raw == "" or raw is None:
                normalized["ears"][ear][str(freq)] = None
                continue
            value = float(raw)
            if value < -10 or value > 120:
                raise ValueError(f"{ear} {freq} Hz threshold out of range")
            normalized["ears"][ear][str(freq)] = round(value, 1)
    return normalized


def response_payload(payload: dict, status: int = 200) -> tuple[int, bytes, str]:
    body = json.dumps(payload, indent=2, sort_keys=True).encode("utf-8")
    return status, body, "application/json; charset=utf-8"


class Handler(BaseHTTPRequestHandler):
    server_version = "openMHAWrapper/0.1"

    def log_message(self, fmt: str, *args: object) -> None:
        print(f"{self.address_string()} - {fmt % args}")

    def read_json(self) -> dict:
        length = int(self.headers.get("content-length", "0"))
        if length == 0:
            return {}
        body = self.rfile.read(length).decode("utf-8")
        return json.loads(body)

    def send_payload(self, status: int, body: bytes, content_type: str) -> None:
        self.send_response(status)
        self.send_header("content-type", content_type)
        self.send_header("content-length", str(len(body)))
        self.send_header("cache-control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def send_json(self, payload: dict, status: int = 200) -> None:
        self.send_payload(*response_payload(payload, status))

    def do_GET(self) -> None:
        parsed = urlparse(self.path)
        if parsed.path.startswith("/api/"):
            self.handle_api_get(parsed)
            return
        self.serve_static(parsed.path)

    def do_POST(self) -> None:
        parsed = urlparse(self.path)
        if not parsed.path.startswith("/api/"):
            self.send_json({"ok": False, "error": "not found"}, 404)
            return
        try:
            payload = self.read_json()
            self.handle_api_post(parsed.path, payload)
        except (ValueError, json.JSONDecodeError) as exc:
            self.send_json({"ok": False, "error": str(exc)}, 400)
        except subprocess.TimeoutExpired:
            self.send_json({"ok": False, "error": "command timed out"}, 504)

    def handle_api_get(self, parsed) -> None:
        query = parse_qs(parsed.query)
        profile = query.get("profile", [DEFAULT_PROFILE])[0]
        try:
            if parsed.path == "/api/status":
                result = run_script("status.sh", profile)
                self.send_json({"ok": result["ok"], "raw": result, "status": parse_status(result["stdout"])})
                return
            if parsed.path == "/api/audiogram":
                self.send_json({"ok": True, "audiogram": load_json("audiogram-latest.json", {})})
                return
            if parsed.path == "/api/query":
                name = query.get("name", ["mode"])[0]
                command = MHA_QUERY_COMMANDS.get(name)
                if command is None:
                    raise ValueError("unknown query")
                result = run_script("send-command.sh", profile, command)
                self.send_json({"ok": result["ok"], "query": name, "raw": result})
                return
        except ValueError as exc:
            self.send_json({"ok": False, "error": str(exc)}, 400)
            return
        self.send_json({"ok": False, "error": "not found"}, 404)

    def handle_api_post(self, path: str, payload: dict) -> None:
        profile = validate_profile(str(payload.get("profile", DEFAULT_PROFILE)))
        if path == "/api/start":
            self.send_json(run_script("start-profile.sh", profile))
            return
        if path == "/api/stop":
            self.send_json(run_script("stop-profile.sh", profile))
            return
        if path == "/api/restart":
            stop_result = run_script("stop-profile.sh", profile)
            start_result = run_script("start-profile.sh", profile)
            self.send_json({"ok": stop_result["ok"] and start_result["ok"], "stop": stop_result, "start": start_result})
            return
        if path == "/api/mode":
            mode = str(payload.get("mode", "muted"))
            command = MHA_MODE_COMMANDS.get(mode)
            if command is None:
                raise ValueError("unknown mode")
            result = run_script("send-command.sh", profile, command)
            state = load_json("frontend-state.json", {})
            state["mode"] = mode
            state["updated_at"] = datetime.now(timezone.utc).isoformat()
            save_json("frontend-state.json", state)
            self.send_json({"ok": result["ok"], "mode": mode, "raw": result})
            return
        if path == "/api/audiogram":
            audiogram = normalize_audiogram(payload)
            save_json("audiogram-latest.json", audiogram)
            self.send_json({"ok": True, "audiogram": audiogram})
            return
        self.send_json({"ok": False, "error": "not found"}, 404)

    def serve_static(self, request_path: str) -> None:
        relative = "index.html" if request_path in ("", "/") else request_path.lstrip("/")
        target = (WEB_ROOT / relative).resolve()
        if WEB_ROOT not in target.parents and target != WEB_ROOT:
            self.send_json({"ok": False, "error": "invalid path"}, 400)
            return
        if not target.exists() or not target.is_file():
            self.send_json({"ok": False, "error": "not found"}, 404)
            return
        content_type = mimetypes.guess_type(str(target))[0] or "application/octet-stream"
        self.send_payload(200, target.read_bytes(), content_type)


def main() -> int:
    parser = argparse.ArgumentParser(description="Run the openMHA wrapper frontend.")
    parser.add_argument("--host", default=os.environ.get("OPENMHA_FRONTEND_HOST", "127.0.0.1"))
    parser.add_argument("--port", type=int, default=int(os.environ.get("OPENMHA_FRONTEND_PORT", "8080")))
    args = parser.parse_args()

    httpd = ThreadingHTTPServer((args.host, args.port), Handler)
    print(f"openMHA wrapper frontend: http://{args.host}:{args.port}")
    httpd.serve_forever()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
