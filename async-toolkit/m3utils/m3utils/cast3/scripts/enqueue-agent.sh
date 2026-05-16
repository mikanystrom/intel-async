#!/bin/bash
#
# enqueue-agent.sh — queue a prompt for an agent
#
# Appends a prompt-file path to the agent's queue. The
# queue-runner daemon picks it up and dispatches it when
# the agent is next idle.
#
# Usage:
#   bash cast3/scripts/enqueue-agent.sh <agent> <prompt-file>
#
# Examples:
#   bash cast3/scripts/enqueue-agent.sh a /tmp/prompt-a-cleanup.txt
#   bash cast3/scripts/enqueue-agent.sh b /tmp/prompt-b-strap.txt
#
# To run multiple tasks on one agent serially:
#   bash cast3/scripts/enqueue-agent.sh a /tmp/task1.txt
#   bash cast3/scripts/enqueue-agent.sh a /tmp/task2.txt
#   bash cast3/scripts/enqueue-agent.sh a /tmp/task3.txt
# All three will run on agent A, one at a time, as A becomes
# idle after each.

set -euo pipefail

AGENT="${1:-}"
PROMPT_FILE="${2:-}"

if [[ -z "$AGENT" || -z "$PROMPT_FILE" ]]; then
    echo "Usage: $0 <agent> <prompt-file>" >&2
    exit 2
fi

if [[ ! "$AGENT" =~ ^[abcd]$ ]]; then
    echo "[enqueue-agent] agent must be one of a, b, c, d (got: $AGENT)" >&2
    exit 2
fi

if [[ ! -f "$PROMPT_FILE" ]]; then
    echo "[enqueue-agent] prompt file not found: $PROMPT_FILE" >&2
    exit 2
fi

# Resolve to absolute path so the daemon can find it later
PROMPT_FILE_ABS="$(cd "$(dirname "$PROMPT_FILE")" && pwd)/$(basename "$PROMPT_FILE")"

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
STATE_DIR="$SCRIPT_DIR/.queue-state"
mkdir -p "$STATE_DIR"
QUEUE_FILE="$STATE_DIR/queue-$AGENT"
echo "$PROMPT_FILE_ABS" >> "$QUEUE_FILE"

LINE_COUNT=$(wc -l < "$QUEUE_FILE" | tr -d ' ')
echo "[enqueue-agent] queued for agent $AGENT (queue depth: $LINE_COUNT)"

# Hint if the daemon isn't running
if ! pgrep -f 'queue-runner.sh' >/dev/null 2>&1; then
    echo "[enqueue-agent] WARNING: queue-runner.sh does not appear to be running" >&2
    echo "[enqueue-agent] start it with: bash cast3/scripts/queue-runner.sh &" >&2
fi
