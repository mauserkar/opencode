#!/bin/sh
set -eu

# Keep code-server state under ~/.code-server (agent-owned and writable even in
# home volumes created by older images, where ~/.config and ~/.local are
# root-owned). PASSWORD is set only for this process so it is not inherited by
# opencode; reuse the OpenCode password unless CODE_SERVER_PASSWORD is set.
XDG_CONFIG_HOME="${HOME}/.code-server/config" \
XDG_DATA_HOME="${HOME}/.code-server/share" \
PASSWORD="${CODE_SERVER_PASSWORD:-${OPENCODE_SERVER_PASSWORD:-opencode}}" \
    code-server --bind-addr 0.0.0.0:8080 --auth password &

exec opencode serve --hostname 0.0.0.0 --port 4096 "$@"
