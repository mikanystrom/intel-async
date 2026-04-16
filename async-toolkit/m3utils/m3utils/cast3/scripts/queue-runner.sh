#!/bin/bash
#
# queue-runner.sh — background daemon that drains per-agent queues
#
# Polls each agent's tmux pane; when the agent is idle and its
# queue is non-empty, pops the front prompt and dispatches it via
# tmux-agents.sh send.  Enforces a global minimum dispatch interval
# and a maximum concurrency limit (MODE).
#
# Usage:
#   bash cast3/scripts/queue-runner.sh &           # defaults
#   MODE=1 bash cast3/scripts/queue-runner.sh &    # serial (one at a time)
#   MODE=2 bash cast3/scripts/queue-runner.sh &    # max 2 concurrent
#   MODE=4 bash cast3/scripts/queue-runner.sh &    # full parallel
#
# Change mode at runtime by writing to /tmp/cast3-queue-mode:
#   echo 1 > /tmp/cast3-queue-mode                 # switch to serial
#   echo 4 > /tmp/cast3-queue-mode                 # switch to parallel
#
# Stop with: pkill -f queue-runner.sh
#
# Logs to /tmp/cast3-queue-runner.log
#
# Per-agent queue files live at /tmp/cast3-queue-{a,b,c,d}.

set -euo pipefail

POLL_INTERVAL="${POLL_INTERVAL:-5}"   # seconds between polls
COOLDOWN="${COOLDOWN:-30}"            # min seconds between any two dispatches
MODE="${MODE:-1}"                     # max concurrent agents (default: serial)

TMP="${TMPDIR:-/tmp}"
LAST_DISPATCH_FILE="$TMP/cast3-queue-last-dispatch"
MODE_FILE="$TMP/cast3-queue-mode"
LOG_FILE="$TMP/cast3-queue-runner.log"
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

AGENTS="a b c d"

# Write initial mode so queue-status.sh can read it
echo "$MODE" > "$MODE_FILE"

log() {
    echo "[$(date '+%H:%M:%S')] $*" | tee -a "$LOG_FILE" >&2
}

agent_is_busy() {
    local agent="$1"
    local session="agent-${agent}"
    if ! tmux has-session -t "$session" 2>/dev/null; then
        return 1
    fi
    tmux capture-pane -t "$session" -p 2>/dev/null \
        | grep -q "esc to interrupt"
}

count_busy() {
    local n=0
    for a in $AGENTS; do
        if agent_is_busy "$a"; then
            n=$((n + 1))
        fi
    done
    echo "$n"
}

get_mode() {
    # Check for runtime mode change
    if [[ -f "$MODE_FILE" ]]; then
        cat "$MODE_FILE"
    else
        echo "$MODE"
    fi
}

cooldown_ok() {
    if [[ ! -f "$LAST_DISPATCH_FILE" ]]; then
        return 0
    fi
    local now last elapsed
    now=$(date +%s)
    last=$(cat "$LAST_DISPATCH_FILE")
    elapsed=$(( now - last ))
    (( elapsed >= COOLDOWN ))
}

dispatch_one() {
    local agent="$1"
    local queue="$TMP/cast3-queue-$agent"
    if [[ ! -f "$queue" || ! -s "$queue" ]]; then
        return 1   # nothing queued
    fi
    if agent_is_busy "$agent"; then
        return 1   # agent still working
    fi
    if ! cooldown_ok; then
        return 1   # global rate limit
    fi

    # Check concurrency limit
    local current_mode busy
    current_mode=$(get_mode)
    busy=$(count_busy)
    if (( busy >= current_mode )); then
        return 1   # at concurrency limit
    fi

    local prompt_file
    prompt_file=$(head -1 "$queue")
    # Pop front (BSD sed needs '' after -i)
    sed -i '' '1d' "$queue"

    if [[ ! -f "$prompt_file" ]]; then
        log "agent $agent: prompt file missing, skipping: $prompt_file"
        return 1
    fi

    log "agent $agent: dispatching $(basename "$prompt_file") (mode=$(get_mode), busy=$busy)"
    bash "$SCRIPT_DIR/tmux-agents.sh" send "$agent" "$(cat "$prompt_file")" >>"$LOG_FILE" 2>&1
    date +%s > "$LAST_DISPATCH_FILE"

    local remaining
    remaining=$(wc -l < "$queue" 2>/dev/null | tr -d ' ' || echo 0)
    log "agent $agent: dispatched OK (queue depth now $remaining)"
    return 0
}

trap 'log "queue-runner stopping"; exit 0' INT TERM

log "queue-runner starting (poll=${POLL_INTERVAL}s cooldown=${COOLDOWN}s mode=${MODE} pid=$$)"

while true; do
    for agent in $AGENTS; do
        dispatch_one "$agent" || true
    done
    sleep "$POLL_INTERVAL"
done
