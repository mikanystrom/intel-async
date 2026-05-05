#!/bin/bash
#
# tmux-agents.sh — set up 4 tmux sessions for CAST-3 agents
#
# Usage: bash scripts/tmux-agents.sh [start|stop|status|send]
#
# start  — create sessions, launch claude in each
# stop   — kill all agent sessions
# status — show what each agent is doing
# send   — send a prompt to one agent: bash scripts/tmux-agents.sh send a "prompt text"
#

set -euo pipefail

# Tmux socket — agents run on this server
TMUX_SOCK="${TMUX_SOCK:-/private/tmp/tmux-501/manager}"
TMUX="tmux -S $TMUX_SOCK"

AGENT_USER="cast3dev"
AGENT_HOME="/Users/${AGENT_USER}"
AGENT_REPO="${AGENT_HOME}/repo/async-toolkit/m3utils/m3utils"
CLAUDE_CMD="sudo -u ${AGENT_USER} env HOME=${AGENT_HOME} claude --dangerously-skip-permissions"

# Each agent gets its own worktree to avoid branch conflicts
agent_dir() {
    local agent="$1"
    echo "${AGENT_HOME}/worktree-${agent}/async-toolkit/m3utils/m3utils"
}

AGENTS="a b c d"

case "${1:-help}" in

start)
    for agent in $AGENTS; do
        SESSION="agent-${agent}"
        REPO_DIR="$(agent_dir "$agent")"
        if $TMUX has-session -t "$SESSION" 2>/dev/null; then
            echo "Session $SESSION already exists, skipping."
        else
            $TMUX new-session -d -s "$SESSION" -c "$REPO_DIR"
            # Long scrollback for debugging
            $TMUX set-option -t "$SESSION" history-limit 50000
            # Log all output to file for post-mortem analysis
            local logdir="${TMPDIR:-/tmp}/cast3-agent-logs"
            mkdir -p "$logdir"
            $TMUX pipe-pane -t "$SESSION" "cat >> ${logdir}/agent-${agent}.log"
            # Small delay to let the session initialize
            sleep 0.5
            $TMUX send-keys -t "$SESSION" "$CLAUDE_CMD" Enter
            echo "Started $SESSION (worktree: $REPO_DIR, log: ${logdir}/agent-${agent}.log)"
        fi
    done
    echo ""
    echo "All agents started. Use:"
    echo "  tmux attach -t agent-a    # to watch agent A"
    echo "  bash scripts/tmux-agents.sh status    # to check all"
    echo "  bash scripts/tmux-agents.sh send a 'prompt'  # to send a prompt"
    ;;

stop)
    for agent in $AGENTS; do
        SESSION="agent-${agent}"
        if $TMUX has-session -t "$SESSION" 2>/dev/null; then
            $TMUX kill-session -t "$SESSION"
            echo "Killed $SESSION"
        else
            echo "$SESSION not running"
        fi
    done
    ;;

status)
    echo "=== Agent Sessions ==="
    for agent in $AGENTS; do
        SESSION="agent-${agent}"
        if $TMUX has-session -t "$SESSION" 2>/dev/null; then
            echo ""
            echo "--- Agent ${agent^^} ($SESSION) ---"
            # Show last 5 lines of the pane
            $TMUX capture-pane -t "$SESSION" -p | tail -5
        else
            echo "Agent ${agent^^}: not running"
        fi
    done
    echo ""
    echo "=== Git Status ==="
    git fetch cast3dev 2>/dev/null
    for agent in $AGENTS; do
        BRANCH="cast3-agent-${agent}"
        echo -n "Agent ${agent^^}: "
        git log "cast3dev/${BRANCH}" --oneline -1 2>/dev/null || echo "no commits"
    done
    ;;

send)
    AGENT="${2:-}"
    PROMPT="${3:-}"
    if [ -z "$AGENT" ] || [ -z "$PROMPT" ]; then
        echo "Usage: bash scripts/tmux-agents.sh send <a|b|c|d> 'prompt text'"
        exit 1
    fi
    SESSION="agent-${AGENT}"
    if ! $TMUX has-session -t "$SESSION" 2>/dev/null; then
        echo "Session $SESSION not running. Start with: bash scripts/tmux-agents.sh start"
        exit 1
    fi
    # Send the prompt as keystrokes
    # Use tmux load-buffer + paste to handle multi-line prompts.
    # Claude Code intercepts multi-line pastes and shows them as
    # "[Pasted text +N lines]" requiring Enter to confirm.
    # We need a delay between paste and Enter so Claude Code has
    # time to process the paste event.
    echo "$PROMPT" | $TMUX load-buffer -
    $TMUX paste-buffer -t "$SESSION"
    sleep 3
    $TMUX send-keys -t "$SESSION" Enter
    echo "Sent prompt to Agent ${AGENT^^}"
    ;;

send-file)
    AGENT="${2:-}"
    FILE="${3:-}"
    if [ -z "$AGENT" ] || [ -z "$FILE" ]; then
        echo "Usage: bash scripts/tmux-agents.sh send-file <a|b|c|d> <file>"
        exit 1
    fi
    SESSION="agent-${AGENT}"
    if ! $TMUX has-session -t "$SESSION" 2>/dev/null; then
        echo "Session $SESSION not running."
        exit 1
    fi
    # Load the file content and paste it
    $TMUX load-buffer "$FILE"
    $TMUX paste-buffer -t "$SESSION"
    $TMUX send-keys -t "$SESSION" Enter
    echo "Sent contents of $FILE to Agent ${AGENT^^}"
    ;;

dispatch)
    # Send prompts to all 4 agents from files
    # Usage: bash scripts/tmux-agents.sh dispatch prompts/
    # Reads: prompts/agent-a.txt, prompts/agent-b.txt, etc.
    DIR="${2:-}"
    if [ -z "$DIR" ]; then
        echo "Usage: bash scripts/tmux-agents.sh dispatch <prompt-dir>"
        exit 1
    fi
    for agent in $AGENTS; do
        FILE="${DIR}/agent-${agent}.txt"
        if [ -f "$FILE" ]; then
            SESSION="agent-${agent}"
            $TMUX load-buffer "$FILE"
            $TMUX paste-buffer -t "$SESSION"
            $TMUX send-keys -t "$SESSION" Enter
            echo "Dispatched to Agent ${agent^^}"
        else
            echo "No prompt for Agent ${agent^^} ($FILE not found)"
        fi
    done
    ;;

help|*)
    echo "Usage: bash scripts/tmux-agents.sh <command>"
    echo ""
    echo "Commands:"
    echo "  start     — create tmux sessions, launch claude in each"
    echo "  stop      — kill all agent sessions"
    echo "  status    — show last 5 lines + latest git commit per agent"
    echo "  send <agent> 'prompt'  — send a prompt to one agent"
    echo "  send-file <agent> <file>  — send a file's contents as prompt"
    echo "  dispatch <dir>  — send prompts/agent-{a,b,c,d}.txt to all agents"
    echo "  help      — this message"
    ;;

esac
