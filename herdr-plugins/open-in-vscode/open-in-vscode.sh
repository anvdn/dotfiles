#!/bin/bash
set -euo pipefail

herdr="${HERDR_BIN_PATH:-herdr}"
mkdir -p "$HERDR_PLUGIN_STATE_DIR"
printf '%s\n' "${HERDR_PLUGIN_CONTEXT_JSON:-}" > "$HERDR_PLUGIN_STATE_DIR/last-context.json"

ws="${HERDR_WORKSPACE_ID:-}"
if [ -z "$ws" ]; then
    echo "no workspace in action context" >&2
    exit 1
fi

info=$("$herdr" workspace get "$ws")
dir=$(jq -r '.result.workspace.worktree.checkout_path // empty' <<<"$info")
if [ -z "$dir" ]; then
    dir=$("$herdr" pane list --workspace "$ws" | jq -r '[.result.panes[] | select(.focused)][0].cwd // .result.panes[0].cwd // empty')
fi
if [ -z "$dir" ] || [ ! -d "$dir" ]; then
    echo "could not resolve a directory for workspace $ws" >&2
    exit 1
fi

open -a "Visual Studio Code" "$dir"
