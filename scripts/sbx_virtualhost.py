#!/usr/bin/env python3
"""Generate Traefik's dynamic/sandboxes.yml from `sbx ls --json`."""

import json
import os
import re
import socket
import subprocess
import sys
from pathlib import Path

UPSTREAM = os.getenv("UPSTREAM", "host.docker.internal")
DOMAIN = os.getenv("DOMAIN", "sbx.localhost")
MAIN_PORT = int(os.getenv("MAIN_PORT", "4096"))
OUTPUT = Path(__file__).resolve().parent.parent / "dynamic" / "sandboxes.yml"


def slug(text):
    return re.sub(r"[^a-z0-9-]+", "-", text.lower()).strip("-")


def build(data):
    boxes = data if isinstance(data, list) else data.get("sandboxes") or []
    routers, services = {}, {}
    for box in boxes:
        if box.get("status") != "running":
            continue
        name = slug(box["name"].removeprefix("opencode-devbox-"))
        for port in box.get("ports") or []:
            if (
                not str(port.get("protocol", "tcp")).startswith("tcp")
                or port.get("protocol") == "tcp6"
            ):
                continue
            inner, outer = port["sandbox_port"], port["host_port"]
            if inner != MAIN_PORT:
                continue
            key = name
            routers[key] = {
                "rule": f"Host(`{key}.{DOMAIN}`)",
                "entryPoints": ["web"],
                "service": key,
            }
            services[key] = {
                "loadBalancer": {"servers": [{"url": f"http://{UPSTREAM}:{outer}"}]}
            }
    return {"http": {"routers": routers, "services": services}} if routers else {}


def daemon_running():
    """Check the daemon without running `sbx ls`, so nothing happens if it is stopped."""
    try:
        raw = subprocess.check_output(
            ["sbx", "daemon", "status", "--json"], timeout=30, stderr=subprocess.DEVNULL
        )
        with socket.socket(socket.AF_UNIX) as sock:
            sock.settimeout(5)
            sock.connect(json.loads(raw)["socket"])
        return True
    except (OSError, subprocess.SubprocessError, ValueError, KeyError):
        return False


def show(config):
    services = config.get("http", {}).get("services", {})
    if not services:
        print("No running VMs exposing port", MAIN_PORT, flush=True)
        return
    print("Mappings for", OUTPUT.name)
    for name, service in services.items():
        url = service["loadBalancer"]["servers"][0]["url"]
        print(
            f"  {name}: http://{name}.{DOMAIN} -> {url} (VM port {MAIN_PORT})",
            flush=True,
        )


def main():
    if not daemon_running():
        print("WARNING: sbx is not running; nothing will be changed", flush=True)
        return 0
    try:
        raw = subprocess.check_output(["sbx", "ls", "--json"], timeout=30)
        config = build(json.loads(raw))
        text = json.dumps(config, indent=2, sort_keys=True) + "\n"
        if OUTPUT.exists() and OUTPUT.read_text() == text:
            return 0
        OUTPUT.parent.mkdir(exist_ok=True)
        tmp = OUTPUT.with_suffix(".tmp")
        tmp.write_text(text)
        tmp.replace(OUTPUT)
        show(config)
        return 0
    except Exception as err:
        print("Error:", err, flush=True)
        return 1


if __name__ == "__main__":
    sys.exit(main())
