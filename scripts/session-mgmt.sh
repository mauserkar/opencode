#!/usr/bin/env bash
set -euo pipefail

DEFAULT_DIR="$WORKSPACE/session-exports"
MAX_SESSIONS=1000

usage() {
  cat <<EOF
Usage:
  $(basename "$0") export [FOLDER] [--project DIR] [--sanitize]
      Export a project's OpenCode sessions to .json files in FOLDER.
      Without --project, the current directory is used.

  $(basename "$0") import [FOLDER]
      Import every .json file in the folder into OpenCode.

  $(basename "$0") list [FOLDER]
      Show the .json files in the backup folder and how many there are.

Examples:
  $(basename "$0") export
  $(basename "$0") export ~/my-backup --sanitize
  $(basename "$0") export ~/my-backup --project ~/code/web
  $(basename "$0") import ~/my-backup
EOF
}

# Project folder name in lowercase, with words separated by _
project_prefix() {
  local root
  root=$(git rev-parse --show-toplevel 2>/dev/null) || root="$PWD"
  python3 -c '
import re, sys, unicodedata
name = unicodedata.normalize("NFKD", sys.argv[1]).encode("ascii", "ignore").decode()
print(re.sub(r"[^a-z0-9]+", "_", name.lower()).strip("_") or "project")
' "$(basename "$root")"
}

export_sessions() {
  local target_dir="$1"
  local sanitize_flag="$2"

  mkdir -p "$target_dir"
  echo "Getting session list..."

  # Extract the IDs with python3 to avoid depending on jq
  local ids
  ids=$(opencode session list --format json --max-count "$MAX_SESSIONS" | python3 -c '
import sys, json
raw = sys.stdin.read().strip()
if not raw:
    sys.exit(0)
try:
    for item in json.loads(raw):
        if "id" in item:
            print(item["id"])
except Exception as e:
    sys.exit(f"Error reading session JSON: {e}")
')

  if [[ -z "$ids" ]]; then
    echo "No sessions found to export."
    return 0
  fi

  local count=0 errors=0 id tmp out prefix
  prefix=$(project_prefix)
  while IFS= read -r id; do
    [[ -z "$id" ]] && continue
    echo "Exporting session: $id..."
    # Write to a temp file so a failed export leaves no broken .json
    out="$target_dir/${prefix}_${id}.json"
    tmp="$out.tmp"
    if opencode session export "$id" ${sanitize_flag:+"$sanitize_flag"} </dev/null >"$tmp"; then
      mv "$tmp" "$out"
      count=$((count + 1))
    else
      rm -f "$tmp"
      echo "  [!] Failed to export $id" >&2
      errors=$((errors + 1))
    fi
  done <<< "$ids"

  echo "Done: $count session(s) exported to '$target_dir', $errors failed."
  [[ $errors -eq 0 ]]
}

import_sessions() {
  local source_dir="$1"

  if [[ ! -d "$source_dir" ]]; then
    echo "Error: folder '$source_dir' does not exist." >&2
    return 1
  fi

  shopt -s nullglob
  local files=("$source_dir"/*.json)
  shopt -u nullglob

  if [[ ${#files[@]} -eq 0 ]]; then
    echo "No .json files found in '$source_dir'."
    return 0
  fi

  local count=0 errors=0 file
  for file in "${files[@]}"; do
    echo "Importing: $(basename "$file")..."
    if opencode session import "$file"; then
      count=$((count + 1))
    else
      echo "  [!] Failed to import $(basename "$file")" >&2
      errors=$((errors + 1))
    fi
  done

  echo "Done: $count imported, $errors failed."
  [[ $errors -eq 0 ]]
}

list_backups() {
  local dir="$1"
  if [[ ! -d "$dir" ]]; then
    echo "Folder '$dir' does not exist."
    return 0
  fi

  shopt -s nullglob
  local files=("$dir"/*.json)
  shopt -u nullglob

  if [[ ${#files[@]} -eq 0 ]]; then
    echo "No .json files in '$dir'."
    return 0
  fi

  ls -lh "${files[@]}"
  echo "Total: ${#files[@]} file(s)."
}

CMD="${1:-}"
shift || true

DIR=""
FLAG=""
PROJECT=""
while [[ $# -gt 0 ]]; do
  arg="$1"
  case "$arg" in
    --sanitize) FLAG="--sanitize" ;;
    --project)
      if [[ -z "${2:-}" ]]; then
        echo "--project needs a folder" >&2
        exit 1
      fi
      PROJECT="$2"
      shift
      ;;
    -*)
      echo "Unknown option: $arg" >&2
      exit 1
      ;;
    *)
      if [[ -n "$DIR" ]]; then
        echo "Unexpected argument: $arg" >&2
        exit 1
      fi
      DIR="$arg"
      ;;
  esac
  shift
done
DIR="${DIR:-$DEFAULT_DIR}"

case "$CMD" in
  export)
    if [[ -n "$PROJECT" ]]; then
      # Make the backup folder absolute before changing directory
      mkdir -p "$DIR"
      DIR=$(cd "$DIR" && pwd)
      cd "$PROJECT"
    fi
    export_sessions "$DIR" "$FLAG"
    ;;
  import) import_sessions "$DIR" ;;
  list) list_backups "$DIR" ;;
  -h | --help | help) usage ;;
  *)
    usage >&2
    exit 1
    ;;
esac