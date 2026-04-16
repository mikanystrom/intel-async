#!/bin/bash
#
# queue-clear.sh — drain queue files
#
# Usage:
#   bash cast3/scripts/queue-clear.sh             # clear all four
#   bash cast3/scripts/queue-clear.sh a c         # clear specific agents

set -euo pipefail

TMP="${TMPDIR:-/tmp}"

if [[ $# -eq 0 ]]; then
    AGENTS="a b c d"
else
    AGENTS="$*"
fi

for agent in $AGENTS; do
    queue="$TMP/cast3-queue-$agent"
    if [[ -f "$queue" ]]; then
        depth=$(wc -l < "$queue" | tr -d ' ')
        rm -f "$queue"
        echo "cleared agent $agent ($depth queued)"
    else
        echo "agent $agent: queue empty"
    fi
done
