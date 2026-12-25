#!/usr/bin/env python3
"""Export, import and list OpenCode session backups."""

import json
import os
import re
import subprocess
import sys
import time
import unicodedata
from pathlib import Path

MAX_SESSIONS = 1000

USAGE = """\
Usage:
  {name} export [FOLDER] [--project DIR] [--sanitize]
      Export a project's OpenCode sessions to .json files in FOLDER.
      Without --project, the current directory is used.

  {name} import [FOLDER]
      Import every .json file in the folder into OpenCode.

  {name} list [FOLDER]
      Show the .json files in the backup folder and how many there are.

Examples:
  {name} export
  {name} export ~/my-backup --sanitize
  {name} export ~/my-backup --project ~/code/web
  {name} import ~/my-backup
"""


def fail(message: str) -> None:
    """Print an error to stderr and exit with status 1."""
    print(message, file=sys.stderr)
    sys.exit(1)


def usage() -> str:
    return USAGE.format(name=Path(sys.argv[0]).name)


def default_dir() -> str:
    workspace = os.environ.get("WORKSPACE")
    if workspace is None:
        fail("Error: WORKSPACE is not set. Set it or pass a FOLDER.")
    return f"{workspace}/session-exports"


def project_prefix() -> str:
    """Project folder name in lowercase, with words separated by _."""
    try:
        result = subprocess.run(
            ["git", "rev-parse", "--show-toplevel"],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
        )
        root = result.stdout.strip() if result.returncode == 0 else ""
    except FileNotFoundError:  # git is not installed
        root = ""

    name = Path(root or os.getcwd()).name
    name = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_") or "project"


def get_session_ids() -> list[str]:
    result = subprocess.run(
        [
            "opencode",
            "session",
            "list",
            "--format",
            "json",
            "--max-count",
            str(MAX_SESSIONS),
        ],
        stdout=subprocess.PIPE,
        check=True,
    )
    try:
        raw = result.stdout.decode("utf-8").strip()
        if not raw:
            return []
        return [str(item["id"]) for item in json.loads(raw) if "id" in item]
    except (ValueError, TypeError) as error:
        fail(f"Error reading session JSON: {error}")


def export_sessions(target_dir: Path, sanitize: bool) -> int:
    target_dir.mkdir(parents=True, exist_ok=True)
    print("Getting session list...", flush=True)

    ids = [session_id for session_id in get_session_ids() if session_id]
    if not ids:
        print("No sessions found to export.")
        return 0

    count = errors = 0
    prefix = project_prefix()
    for session_id in ids:
        print(f"Exporting session: {session_id}...", flush=True)
        out = target_dir / f"{prefix}_{session_id}.json"
        # Write to a temp file so a failed export leaves no broken .json
        tmp = out.with_name(out.name + ".tmp")

        command = ["opencode", "session", "export", session_id]
        if sanitize:
            command.append("--sanitize")

        with tmp.open("wb") as handle:
            result = subprocess.run(command, stdin=subprocess.DEVNULL, stdout=handle)

        if result.returncode == 0:
            tmp.replace(out)
            count += 1
        else:
            tmp.unlink(missing_ok=True)
            print(f"  [!] Failed to export {session_id}", file=sys.stderr)
            errors += 1

    print(f"Done: {count} session(s) exported to '{target_dir}', {errors} failed.")
    return 1 if errors else 0


def json_files(folder: Path) -> list[Path]:
    # Like the shell's *.json, skip hidden files
    return sorted(p for p in folder.glob("*.json") if not p.name.startswith("."))


def import_sessions(source_dir: Path) -> int:
    if not source_dir.is_dir():
        print(f"Error: folder '{source_dir}' does not exist.", file=sys.stderr)
        return 1

    files = json_files(source_dir)
    if not files:
        print(f"No .json files found in '{source_dir}'.")
        return 0

    count = errors = 0
    for file in files:
        print(f"Importing: {file.name}...", flush=True)
        if subprocess.run(["opencode", "session", "import", str(file)]).returncode == 0:
            count += 1
        else:
            print(f"  [!] Failed to import {file.name}", file=sys.stderr)
            errors += 1

    print(f"Done: {count} imported, {errors} failed.")
    return 1 if errors else 0


def human_size(size: float) -> str:
    for unit in ("B", "K", "M", "G"):
        if size < 1024:
            break
        size /= 1024
    else:
        unit = "T"
    return f"{size:.0f}{unit}" if unit == "B" else f"{size:.1f}{unit}"


def list_backups(folder: Path) -> int:
    if not folder.is_dir():
        print(f"Folder '{folder}' does not exist.")
        return 0

    files = json_files(folder)
    if not files:
        print(f"No .json files in '{folder}'.")
        return 0

    for file in files:
        info = file.stat()
        date = time.strftime("%Y-%m-%d %H:%M", time.localtime(info.st_mtime))
        print(f"{human_size(info.st_size):>8}  {date}  {file}")
    print(f"Total: {len(files)} file(s).")
    return 0


def parse_args(args: list[str]) -> tuple[str, str, bool, str]:
    command = args[0] if args else ""
    folder = project = ""
    sanitize = False

    rest = iter(args[1:])
    for arg in rest:
        if arg == "--sanitize":
            sanitize = True
        elif arg == "--project":
            project = next(rest, "")
            if not project:
                fail("--project needs a folder")
        elif arg.startswith("-"):
            fail(f"Unknown option: {arg}")
        elif folder:
            fail(f"Unexpected argument: {arg}")
        else:
            folder = arg

    return command, folder, sanitize, project


def main() -> int:
    command, folder, sanitize, project = parse_args(sys.argv[1:])

    if command in ("-h", "--help", "help"):
        print(usage(), end="")
        return 0
    if command not in ("export", "import", "list"):
        print(usage(), end="", file=sys.stderr)
        return 1

    target = Path(folder or default_dir())

    if command == "import":
        return import_sessions(target)
    if command == "list":
        return list_backups(target)

    if project:
        target.mkdir(parents=True, exist_ok=True)
        target = target.resolve()
        os.chdir(project)
    return export_sessions(target, sanitize)


if __name__ == "__main__":
    try:
        sys.exit(main())
    except subprocess.CalledProcessError as error:
        sys.exit(error.returncode)
    except OSError as error:
        fail(f"Error: {error}")
    except KeyboardInterrupt:
        sys.exit(130)
