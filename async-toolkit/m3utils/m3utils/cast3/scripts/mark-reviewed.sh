#!/bin/bash
#
# mark-reviewed.sh — mark a prompt file as reviewed
#
# Usage:
#   bash cast3/scripts/mark-reviewed.sh /tmp/prompt-foo.txt
#
# Creates a marker file that the queue runner checks before
# dispatching dependent tasks with NEEDS-REVIEW.

set -euo pipefail

if [[ $# -lt 1 ]]; then
    echo "usage: mark-reviewed.sh <prompt-file>" >&2
    exit 1
fi

TMP="${TMPDIR:-/tmp}"
prompt_file="$1"

if [[ ! -f "$prompt_file" ]]; then
    echo "warning: prompt file not found: $prompt_file" >&2
fi

# Create marker using same hash as queue-runner.sh
marker="$TMP/cast3-reviewed-$(echo "$prompt_file" | md5 -q 2>/dev/null \
         || md5sum <<< "$prompt_file" | cut -d' ' -f1)"
date > "$marker"
echo "[mark-reviewed] $prompt_file -> $marker"
