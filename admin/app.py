from __future__ import annotations

import json
import os
import subprocess
from pathlib import Path

from flask import Flask, flash, redirect, render_template, request, url_for

APP_HOST = "127.0.0.1"
APP_PORT = 8080
INSTALL_DIR = Path("/opt/bedrock")
STATE_FILE = Path("/var/lib/mc-admin/last-update.json")
PROPERTIES_FILE = INSTALL_DIR / "server.properties"
ALLOWLIST_FILE = INSTALL_DIR / "allowlist.json"
PERMISSIONS_FILE = INSTALL_DIR / "permissions.json"
VERSION_FILE = INSTALL_DIR / ".installed-version"
CONSOLE_LOG = INSTALL_DIR / "logs" / "console.log"

app = Flask(__name__)
app.secret_key = os.environ.get("MC_ADMIN_SECRET", "replace-me")


def run_command(*args: str) -> tuple[bool, str]:
    try:
        result = subprocess.run(
            list(args),
            check=True,
            capture_output=True,
            text=True,
        )
        return True, (result.stdout or result.stderr).strip()
    except subprocess.CalledProcessError as exc:
        return False, (exc.stdout or exc.stderr or str(exc)).strip()


def read_text(path: Path, default: str = "") -> str:
    try:
        return path.read_text(encoding="utf-8")
    except FileNotFoundError:
        return default


def save_text(path: Path, content: str) -> None:
    path.write_text(content.rstrip() + "\n", encoding="utf-8")


def service_active(name: str) -> bool:
    result = subprocess.run(
        ["systemctl", "is-active", "--quiet", name],
        check=False,
    )
    return result.returncode == 0


def bedrock_active() -> bool:
    result = subprocess.run(
        ["tmux", "has-session", "-t", "bedrock"],
        check=False,
        capture_output=True,
        text=True,
    )
    return result.returncode == 0


def parse_properties(content: str) -> dict[str, str]:
    props: dict[str, str] = {}
    for line in content.splitlines():
        stripped = line.strip()
        if not stripped or stripped.startswith("#") or "=" not in stripped:
            continue
        key, value = stripped.split("=", 1)
        props[key] = value
    return props


def read_update_state() -> dict[str, str]:
    if not STATE_FILE.exists():
        return {}
    try:
        return json.loads(STATE_FILE.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return {"result": "error", "message": "Update state file is invalid JSON."}


@app.get("/")
def index():
    properties_text = read_text(PROPERTIES_FILE, "server-name=Bedrock Server\n")
    properties = parse_properties(properties_text)
    return render_template(
        "index.html",
        bedrock_active=bedrock_active(),
        admin_active=service_active("mc-admin.service"),
        console_active=service_active("bedrock-console.service"),
        properties_text=properties_text,
        properties=properties,
        allowlist_text=read_text(ALLOWLIST_FILE, "[]\n"),
        permissions_text=read_text(PERMISSIONS_FILE, "[]\n"),
        installed_version=read_text(VERSION_FILE).strip() or "unknown",
        update_state=read_update_state(),
        console_log="\n".join(read_text(CONSOLE_LOG).splitlines()[-40:]),
    )


@app.post("/save/properties")
def save_properties():
    save_text(PROPERTIES_FILE, request.form.get("content", ""))
    flash("Saved server.properties.", "success")
    return redirect(url_for("index"))


@app.post("/save/json/<target>")
def save_json(target: str):
    file_map = {
        "allowlist": ALLOWLIST_FILE,
        "permissions": PERMISSIONS_FILE,
    }
    path = file_map.get(target)
    if path is None:
        flash("Unknown config target.", "error")
        return redirect(url_for("index"))

    content = request.form.get("content", "")
    try:
        parsed = json.loads(content or "[]")
    except json.JSONDecodeError as exc:
        flash(f"Invalid JSON: {exc}", "error")
        return redirect(url_for("index"))

    path.write_text(json.dumps(parsed, indent=2) + "\n", encoding="utf-8")
    flash(f"Saved {path.name}.", "success")
    return redirect(url_for("index"))


@app.post("/action/<name>")
def action(name: str):
    action_map = {
        "start": ("systemctl", "start", "bedrock.service"),
        "stop": ("systemctl", "stop", "bedrock.service"),
        "restart": ("systemctl", "restart", "bedrock.service"),
        "backup": ("/usr/local/bin/backup-bedrock",),
        "update": ("/usr/local/bin/update-bedrock",),
    }
    cmd = action_map.get(name)
    if cmd is None:
        flash("Unknown action.", "error")
        return redirect(url_for("index"))

    ok, output = run_command(*cmd)
    flash(output or f"{name} finished.", "success" if ok else "error")
    return redirect(url_for("index"))


@app.post("/command")
def command():
    payload = request.form.get("command", "").strip()
    if not payload:
        flash("Command cannot be empty.", "error")
        return redirect(url_for("index"))

    ok, output = run_command("/usr/local/bin/mcctl", "command", payload)
    flash(output or f"Sent command: {payload}", "success" if ok else "error")
    return redirect(url_for("index"))


if __name__ == "__main__":
    app.run(host=APP_HOST, port=APP_PORT)
