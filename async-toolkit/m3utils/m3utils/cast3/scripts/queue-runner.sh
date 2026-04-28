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
# Per-agent queue files live at $TMPDIR/cast3-queue-{a,b,c,d}.
# Edit them directly with $EDITOR to reorder, remove, or insert tasks.
#
# Dependencies: a prompt file may declare dependencies via a header:
#   # DEPENDS: /tmp/prompt-foo.txt /tmp/prompt-bar.txt
# The queue runner will NOT dispatch that prompt until none of its
# dependencies remain in any queue (i.e., they have all been
# dispatched or were never queued).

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

# Check whether a prompt file's dependencies are satisfied.
# A prompt may declare dependencies via a header line:
#   # DEPENDS: /tmp/prompt-foo.txt /tmp/prompt-bar.txt
# A dependency is "satisfied" when it is NOT in any queue any longer
# (either already dispatched or never queued).  Returns 0 if satisfied,
# 1 if blocked.
deps_satisfied() {
    local prompt_file="$1"
    local deps dep q
    deps=$(grep -E '^#[[:space:]]*DEPENDS:' "$prompt_file" 2>/dev/null \
           | sed 's/^#[[:space:]]*DEPENDS:[[:space:]]*//')
    if [[ -z "$deps" ]]; then
        return 0   # no dependencies
    fi
    for dep in $deps; do
        for q in $TMP/cast3-queue-a $TMP/cast3-queue-b \
                 $TMP/cast3-queue-c $TMP/cast3-queue-d; do
            if [[ -f "$q" ]] && grep -Fxq "$dep" "$q"; then
                return 1   # dep still queued somewhere
            fi
        done
    done
    return 0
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

    # Check dependencies BEFORE popping
    if [[ -f "$prompt_file" ]] && ! deps_satisfied "$prompt_file"; then
        # Front of queue has unsatisfied dependencies; wait.
        return 1
    fi

    # Pop front (BSD sed needs '' after -i)
    sed -i '' '1d' "$queue"

    if [[ ! -f "$prompt_file" ]]; then
        log "agent $agent: prompt file missing, skipping: $prompt_file"
        return 1
    fi

    # Archive the prompt
    local ts
    ts=$(date '+%Y%m%d@%H:%M:%S')
    cp "$prompt_file" "$PROMPT_LOG_DIR/prompt.agent-${agent}.${ts}"

    log "agent $agent: dispatching $(basename "$prompt_file") (mode=$(get_mode), busy=$busy)"
    bash "$SCRIPT_DIR/tmux-agents.sh" send "$agent" "$(cat "$prompt_file")" >>"$LOG_FILE" 2>&1
    date +%s > "$LAST_DISPATCH_FILE"

    local remaining
    remaining=$(wc -l < "$queue" 2>/dev/null | tr -d ' ' || echo 0)
    log "agent $agent: dispatched OK (queue depth now $remaining)"
    return 0
}

NOTIFY_INTERVAL="${NOTIFY_INTERVAL:-3600}"  # seconds between supervisor pings
PROMPT_LOG_DIR="$TMP/cast3-prompt-log"
mkdir -p "$PROMPT_LOG_DIR"
LAST_NOTIFY_FILE="$TMP/cast3-queue-last-notify"

notify_supervisor() {
    # Send a status ping to the supervisor tmux session
    if ! tmux has-session -t supervisor 2>/dev/null; then
        return
    fi
    local now last elapsed
    now=$(date +%s)
    if [[ -f "$LAST_NOTIFY_FILE" ]]; then
        last=$(cat "$LAST_NOTIFY_FILE")
        elapsed=$(( now - last ))
        if (( elapsed < NOTIFY_INTERVAL )); then
            return
        fi
    fi
    echo "$now" > "$LAST_NOTIFY_FILE"

    local status=""
    for a in $AGENTS; do
        local q="$TMP/cast3-queue-$a"
        local depth=0
        [[ -f "$q" ]] && depth=$(wc -l < "$q" | tr -d ' ')
        if agent_is_busy "$a"; then
            status="${status}${a}:BUSY(q=$depth) "
        else
            status="${status}${a}:idle(q=$depth) "
        fi
    done
    # Load message template from config file
    local template_file="${SCRIPT_DIR}/queue-runner-message.conf"
    local template
    if [[ -f "$template_file" ]]; then
        template=$(cat "$template_file")
    else
        template="%STATUS%"
    fi
    local msg="${template//%STATUS%/[queue-runner hourly] $(date '+%H:%M') | ${status}}"
    log "$msg"
    # Notify supervisor session
    tmux send-keys -t supervisor "$msg" Enter 2>/dev/null || true
}

trap 'log "queue-runner stopping"; exit 0' INT TERM

log "queue-runner starting (poll=${POLL_INTERVAL}s cooldown=${COOLDOWN}s mode=${MODE} notify=${NOTIFY_INTERVAL}s pid=$$)"

while true; do
    for agent in $AGENTS; do
        dispatch_one "$agent" || true
    done
    notify_supervisor
    sleep "$POLL_INTERVAL"
done
