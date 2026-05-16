#!/bin/bash
#
# queue-status.sh — show queue and agent state
#
# Usage:
#   bash cast3/scripts/queue-status.sh

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
STATE_DIR="$SCRIPT_DIR/.queue-state"
AGENTS="a b c d"
TMUX_SOCK="${TMUX_SOCK:-/private/tmp/tmux-501/manager}"
TMUX_CMD="tmux -S $TMUX_SOCK"

agent_state() {
    local agent="$1"
    local session="agent-${agent}"
    if ! $TMUX_CMD has-session -t "$session" 2>/dev/null; then
        echo "no-session"
        return
    fi
    if $TMUX_CMD capture-pane -t "$session" -p 2>/dev/null | grep -q "esc to interrupt"; then
        echo "BUSY"
    else
        echo "idle"
    fi
}

if pgrep -f 'queue-runner.sh' >/dev/null 2>&1; then
    PID=$(pgrep -f 'queue-runner.sh' | head -1)
    echo "queue-runner: RUNNING (pid $PID)"
else
    echo "queue-runner: NOT RUNNING"
    echo "  start with: bash cast3/scripts/queue-runner.sh &"
fi
echo ""

if [[ -f "$STATE_DIR/mode" ]]; then
    mode=$(cat "$STATE_DIR/mode")
    echo "mode: $mode (max $mode concurrent)"
else
    echo "mode: unknown"
fi

if [[ -f "$STATE_DIR/last-dispatch" ]]; then
    last=$(cat "$STATE_DIR/last-dispatch")
    now=$(date +%s)
    elapsed=$(( now - last ))
    echo "last dispatch: ${elapsed}s ago"
else
    echo "last dispatch: never"
fi
echo ""

printf '%-7s  %-10s  %-6s  %s\n' "AGENT" "STATE" "QUEUE" "NEXT-PROMPT"
printf '%-7s  %-10s  %-6s  %s\n' "-----" "-----" "-----" "-----------"

for agent in $AGENTS; do
    state=$(agent_state "$agent")
    queue_file="$STATE_DIR/queue-$agent"
    if [[ -f "$queue_file" && -s "$queue_file" ]]; then
        depth=$(wc -l < "$queue_file" | tr -d ' ')
        next=$(basename "$(head -1 "$queue_file")")
    else
        depth=0
        next="-"
    fi
    printf '%-7s  %-10s  %-6s  %s\n' "$agent" "$state" "$depth" "$next"
done
