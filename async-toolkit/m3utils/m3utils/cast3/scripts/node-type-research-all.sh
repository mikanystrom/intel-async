#!/bin/bash
#
# node-type-research-all.sh — launch phase 1 (research) for all node types
#
# Skips any node type that already has a research report in the shared dir.
# Distributes round-robin across agents a, b, c, d.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SHARED="/Users/cast3dev/shared/node-reports"

ALL_NODES=(
  id
  assign
  var-decl
  formal
  type-def
  const-def
  send
  recv
  sel
  loop
  seq
  par
  block
  call
  apply
  call-qualified
  chp-proc-def
  chp-task-def
  func-def
  nat-type
  bits-type
  int-type
  bool-type
  sbits-type
  record-type
  enum-type
  set-type
  array-type
  represents-type
  qualified-type
  named-type
  instantiated-type
  open-array-type
  process-type
  channel-type
  port-def
  chan-decl
  interface
  module
  generic-interface
  generic-module
  instance
  reveal
  member-access
  array-access
  unpack
  pack
  simple-if
  print
  skip
  assert
  ghost-assign
  var-decl-init
  method-call
  encoding-explicit
)

AGENTS=(a b c d)
idx=0
queued=0
skipped=0

for node in "${ALL_NODES[@]}"; do
  if [[ -f "$SHARED/${node}-research.md" ]]; then
    echo "SKIP: $node (research already exists)"
    skipped=$((skipped + 1))
    continue
  fi
  agent="${AGENTS[$((idx % 4))]}"
  bash "$SCRIPT_DIR/node-type-task.sh" 1-research "$node" 2>&1 | tail -1
  idx=$((idx + 1))
  queued=$((queued + 1))
done

echo ""
echo "Done. Queued: $queued, Skipped: $skipped"
