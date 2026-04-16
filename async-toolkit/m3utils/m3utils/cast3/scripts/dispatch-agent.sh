#!/bin/bash
#
# dispatch-agent.sh — rate-limited agent dispatcher
#
# Sends a prompt to one of the agent tmux sessions, ensuring at least
# MIN_INTERVAL seconds have elapsed since the previous dispatch (any
# agent). Blocks (sleeps) until the rate-limit window opens.
#
# State is kept in a single timestamp file in $TMPDIR; the script is
# intended to be called sequentially from the supervising shell, not
# concurrently.
#
# Usage:
#   bash cast3/scripts/dispatch-agent.sh <agent> <prompt-file> [min-interval-seconds]
#
# Examples:
#   bash cast3/scripts/dispatch-agent.sh b /tmp/prompt-b.txt
#   bash cast3/scripts/dispatch-agent.sh d /tmp/prompt-d.txt 90
#
# Default min-interval is 60 seconds.

set -euo pipefail

AGENT="${1:-}"
PROMPT_FILE="${2:-}"
MIN_INTERVAL="${3:-60}"

if [[ -z "$AGENT" || -z "$PROMPT_FILE" ]]; then
    echo "Usage: $0 <agent> <prompt-file> [min-interval-seconds]" >&2
    exit 2
fi

if [[ ! -f "$PROMPT_FILE" ]]; then
    echo "[dispatch-agent] prompt file not found: $PROMPT_FILE" >&2
    exit 2
fi

STATE_FILE="${TMPDIR:-/tmp}/cast3-dispatch-last"
NOW=$(date +%s)

if [[ -f "$STATE_FILE" ]]; then
    LAST=$(cat "$STATE_FILE")
    ELAPSED=$(( NOW - LAST ))
    WAIT=$(( MIN_INTERVAL - ELAPSED ))
    if (( WAIT > 0 )); then
        echo "[dispatch-agent] last dispatch ${ELAPSED}s ago; sleeping ${WAIT}s before dispatching to agent $AGENT" >&2
        sleep "$WAIT"
    fi
fi

date +%s > "$STATE_FILE"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
echo "[dispatch-agent] sending prompt to agent $AGENT (interval=${MIN_INTERVAL}s)" >&2
bash "$SCRIPT_DIR/tmux-agents.sh" send "$AGENT" "$(cat "$PROMPT_FILE")"
