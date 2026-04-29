#!/bin/bash
#
# agent-watcher.sh — notify the supervisor when agents go idle.
#
# Polls the agent tmux sessions every POLL_INTERVAL seconds (default 15).
# Tracks per-agent busy state by scraping the tmux pane for the
# "esc to interrupt" indicator.  Sends a notification to the supervisor
# tmux session whenever ANY agent transitions from busy → idle.
#
# Setup:
#   1. Start the supervisor in a tmux session of its own:
#        tmux new -s supervisor
#        claude
#   2. Start the agents:
#        bash cast3/scripts/tmux-agents.sh start
#   3. Start this watcher in the background:
#        bash cast3/scripts/agent-watcher.sh &
#
# Stop with: pkill -f agent-watcher.sh
#

set -uo pipefail

# --- Configuration ---
SUPERVISOR_SESSION="${SUPERVISOR_SESSION:-supervisor}"
AGENTS="${AGENTS:-a b c d}"
POLL_INTERVAL="${POLL_INTERVAL:-15}"
LOG_FILE="${LOG_FILE:-/tmp/agent-watcher.log}"

log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

# Returns 0 if the agent's tmux pane shows "esc to interrupt".
agent_is_busy() {
    local agent="$1"
    local session="agent-${agent}"
    if ! tmux has-session -t "$session" 2>/dev/null; then
        return 1
    fi
    tmux capture-pane -t "$session" -p 2>/dev/null \
        | grep -q "esc to interrupt"
}

notify_supervisor() {
    local message="$1"
    if ! tmux has-session -t "$SUPERVISOR_SESSION" 2>/dev/null; then
        log "supervisor session '$SUPERVISOR_SESSION' not found; cannot notify"
        return 1
    fi
    local buf="buf-watcher-$$"
    echo "$message" | tmux load-buffer -b "$buf" -
    tmux paste-buffer -b "$buf" -t "$SUPERVISOR_SESSION"
    tmux delete-buffer -b "$buf" 2>/dev/null
    sleep 1
    tmux send-keys -t "$SUPERVISOR_SESSION" Enter
    log "notified supervisor: $message"
}

# Per-agent state: "busy" or "idle".  Initially mark all as the
# CURRENT state so we don't fire on startup.
declare -A state
declare -A notified
for a in $AGENTS; do
    if agent_is_busy "$a"; then
        state[$a]="busy"
    else
        state[$a]="idle"
    fi
    log "  initial state agent $a: ${state[$a]}"
done

log "agent-watcher started"
log "  supervisor:    $SUPERVISOR_SESSION"
log "  agents:        $AGENTS"
log "  poll interval: ${POLL_INTERVAL}s"

while true; do
    for a in $AGENTS; do
        if agent_is_busy "$a"; then
            current="busy"
            notified[$a]=0
        else
            current="idle"
            # Notify once on busy→idle, but only if we saw busy first
            if [ "${state[$a]}" = "busy" ] && [ "${notified[$a]:-0}" = "0" ]; then
                log "agent $a: busy → idle"
                notify_supervisor "[[[agent $a finished]]]"
                notified[$a]=1
            fi
        fi
        state[$a]="$current"
    done
    sleep "$POLL_INTERVAL"
done
