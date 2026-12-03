#!/bin/bash
# Claude hook: alert when Claude needs attention — amber workspace pill, sound.
# Triggered by: Stop (Claude finished responding)
#               PermissionRequest (permission dialog appears)
#
# Toggles (all enabled by default; set to "0" to skip):
#   HUB_CLAUDE_NOTIFY_COLOR — amber border on the Hub Bar workspace pill
#   HUB_CLAUDE_NOTIFY_SOUND — play alert sound (set to a file path for custom sound)

set -euo pipefail

INPUT=$(cat)

# Skip non-interactive invocations (e.g. claude -p from scripts)
is_non_interactive() {
    local pid=$$
    while [ "$pid" -gt 1 ]; do
        local cmd
        cmd=$(ps -p "$pid" -o args= 2>/dev/null)
        if echo "$cmd" | grep -qE '(^|/)claude[^ ]* ' && echo "$cmd" | grep -qE '(^| )(-p|--print)( |$)'; then
            return 0
        fi
        pid=$(ps -p "$pid" -o ppid= 2>/dev/null | tr -d ' ')
        [ -z "$pid" ] && break
    done
    return 1
}

if is_non_interactive; then
    exit 0
fi

CWD=$(echo "$INPUT" | jq -r '.cwd // ""')

WORKSPACES_FILE="$HOME/.config/hub/workspaces.json"
WS_ID=""
WS_NAME=""

# Prefer the env var set by hub's prompt wrapper when launching any terminal
# with a prompt — it's exact and works even when two workspaces share the same
# directory. Fall back to longest-prefix cwd match otherwise.
# HUB_WORKSPACE_UID survives `hub reorder`; HUB_WORKSPACE_ID can go stale when a
# workspace changes ID, so it only counts while the workspace path still contains cwd.
if [ -n "${HUB_WORKSPACE_UID:-}" ] && [ -f "$WORKSPACES_FILE" ]; then
    _MATCH=$(jq -r --arg uid "$HUB_WORKSPACE_UID" '.[] | select(.uid == $uid) | [.workspace_id, .name] | @tsv' "$WORKSPACES_FILE" 2>/dev/null | head -1)
    if [ -n "$_MATCH" ]; then
        IFS=$'\t' read -r WS_ID WS_NAME <<< "$_MATCH"
    fi
fi
if [ -z "$WS_ID" ] && [ -n "${HUB_WORKSPACE_ID:-}" ] && [ -f "$WORKSPACES_FILE" ]; then
    _MATCH=$(jq -r --arg id "$HUB_WORKSPACE_ID" --arg cwd "$CWD" '.[] | select(.workspace_id == $id and (.uid // "") == "" or (.workspace_id == $id and $cwd != "" and (.path as $p | $cwd == $p or ($cwd | startswith($p + "/"))))) | [.workspace_id, .name] | @tsv' "$WORKSPACES_FILE" 2>/dev/null | head -1)
    if [ -n "$_MATCH" ]; then
        IFS=$'\t' read -r WS_ID WS_NAME <<< "$_MATCH"
    fi
fi

if [ -z "$WS_ID" ] && [ -n "$CWD" ] && [ -f "$WORKSPACES_FILE" ]; then
    _BEST_LEN=0
    _TIED=false
    _BEST_ID=""
    _BEST_NAME=""
    while IFS=$'\t' read -r id name path; do
        [ -z "$path" ] && continue
        if [[ "$CWD" == "$path" || "$CWD" == "$path"/* ]]; then
            _LEN="${#path}"
            if [ "$_LEN" -gt "$_BEST_LEN" ]; then
                _BEST_LEN="$_LEN"
                _BEST_ID="$id"
                _BEST_NAME="$name"
                _TIED=false
            elif [ "$_LEN" -eq "$_BEST_LEN" ] && [ -n "$_BEST_ID" ] && [ "$id" != "$_BEST_ID" ]; then
                _TIED=true
            fi
        fi
    done < <(jq -r '.[] | [.workspace_id, .name, .path] | @tsv' "$WORKSPACES_FILE" 2>/dev/null)
    if [ -n "$_BEST_ID" ] && [ "$_TIED" != "true" ]; then
        WS_ID="$_BEST_ID"
        WS_NAME="$_BEST_NAME"
    fi
fi

HUB_PATH_FILE="$HOME/.config/hub/hub_path"
HUB_SCRIPT=""
[ -f "$HUB_PATH_FILE" ] && HUB_SCRIPT="$(cat "$HUB_PATH_FILE" 2>/dev/null || true)"

# --- Workspace state on Stop/PermissionRequest ---
# Always clear any active-state flag for this workspace so blue pulsing never sticks.
# If color notifications are enabled, set the amber attention state.
if [ -n "$WS_ID" ]; then
    rm -f "${HUB_CLAUDE_STATE_DIR:-/tmp}/hub_claude_active_${WS_ID}" "${HUB_CLAUDE_STATE_DIR:-/tmp}/hub_claude_pid_${WS_ID}"
    if [ "${HUB_CLAUDE_NOTIFY_COLOR:-1}" != "0" ]; then
        touch "${HUB_CLAUDE_STATE_DIR:-/tmp}/hub_claude_alert_${WS_ID}"
    else
        rm -f "${HUB_CLAUDE_STATE_DIR:-/tmp}/hub_claude_alert_${WS_ID}"
    fi
    [ -n "$HUB_SCRIPT" ] && "$HUB_SCRIPT" bar-refresh 2>/dev/null &
fi

# --- Sound ---
# Detach stdio so the hook pipe closes immediately — otherwise afplay holds
# stdout/stderr open and Claude Code stalls until the sound finishes.
if [ "${HUB_CLAUDE_NOTIFY_SOUND:-1}" != "0" ]; then
    if [ -n "${HUB_CLAUDE_NOTIFY_SOUND:-}" ] && [ "${HUB_CLAUDE_NOTIFY_SOUND}" != "1" ] && [ -f "${HUB_CLAUDE_NOTIFY_SOUND}" ]; then
        afplay "${HUB_CLAUDE_NOTIFY_SOUND}" </dev/null >/dev/null 2>&1 &
    else
        afplay /System/Library/Sounds/Funk.aiff </dev/null >/dev/null 2>&1 &
    fi
fi
