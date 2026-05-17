#!/bin/bash
#
# node-type-task.sh — generate and dispatch a node-type migration task
#
# Usage:
#   bash scripts/node-type-task.sh <phase> <node-type>
#
# Phases:
#   1-research   Find existing accessors/constructors and usage sites
#   2-build      Create node-TYPE.scm following the template
#   3-review     Review the node file for completeness/correctness
#   4-migrate    Update all call sites to use constructors/accessors
#   5-test       Verify everything passes, report any breakage
#   6-final      Final review — zero bare access, zero raw construction
#
# Examples:
#   bash scripts/node-type-task.sh 1-research assign
#   bash scripts/node-type-task.sh 2-build formal
#   bash scripts/node-type-task.sh 4-migrate id
#
# The task is dispatched to a randomly chosen idle agent.
# The agent is /clear'd before receiving the task.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
TMUX_SOCK="${TMUX_SOCK:-/private/tmp/tmux-501/manager}"
TMUX_CMD="tmux -S $TMUX_SOCK"
AGENTS=(a b c d)

# Parse --clear flag
CLEAR=false
args=()
for arg in "$@"; do
    if [[ "$arg" == "--clear" ]]; then
        CLEAR=true
    else
        args+=("$arg")
    fi
done

if [[ ${#args[@]} -ne 2 ]]; then
    echo "Usage: $0 [--clear] <phase> <node-type>"
    echo "Phases: 1-research 2-build 3-review 4-migrate 5-test 6-final"
    echo "  --clear: send /clear to the agent before enqueueing"
    exit 1
fi

PHASE="${args[0]}"
NODE_TYPE="${args[1]}"

# Deterministic agent assignment based on node type name.
# Same node type always goes to the same agent — no duplicates.
hash=0
for (( i=0; i<${#NODE_TYPE}; i++ )); do
    hash=$(( (hash + $(printf '%d' "'${NODE_TYPE:$i:1}")) % 4 ))
done
AGENT="${AGENTS[$hash]}"
PROMPT_FILE="/tmp/prompt-node-${NODE_TYPE}-${PHASE}.txt"

# ===================================================================
# Generate prompt based on phase
# ===================================================================

case "$PHASE" in

1-research)
cat > "$PROMPT_FILE" << EOF
FIRST: git fetch origin && git merge origin/csp-decomposition

DO NOT WRITE CODE. Research and report only.

# Task: Research node type '${NODE_TYPE}' (#136)

## Questions to answer

1. Does a node file already exist for '${NODE_TYPE}'?
   Check: cast3/elaborate/src/node-${NODE_TYPE}.scm

2. Are there existing accessors in cast3-accessors.scm for this type?
   Grep for '${NODE_TYPE}' in cast3/elaborate/src/cast3-accessors.scm

3. What is the node layout? Find construction sites:
   grep -rn "\\\`(${NODE_TYPE} \|list '${NODE_TYPE}" cast3/elaborate/src/ cast3c/src/

4. How many PRODUCERS exist? (places that create this node)

5. How many CONSUMERS exist? (places that dispatch on this tag)
   grep -rn "'${NODE_TYPE})" cast3/elaborate/src/ cast3c/src/

6. Are there variant forms? (e.g., legacy names for the same concept)

7. What are the fields? List each positional field with its type
   (symbol, sexp, number, list, etc.) based on actual usage.

## Output

Write report to: /Users/cast3dev/shared/node-reports/${NODE_TYPE}-research.md

Format:
- Layout: (${NODE_TYPE} FIELD1 FIELD2 ...)
- Field types: FIELD1=symbol, FIELD2=type-sexp, etc.
- Existing accessors: list them or "NONE"
- Producer count: N sites in M files
- Consumer count: N sites in M files
- Variants: list or "NONE"

DO NOT COMMIT. This is a working file for the next phase.
EOF
;;

2-build)
cat > "$PROMPT_FILE" << EOF
FIRST: git fetch origin && git merge origin/csp-decomposition

# Task: Build node file for '${NODE_TYPE}' (#136)

## Template

Follow the template in cast3/elaborate/src/node-var-decl.scm exactly.

## Instructions

1. Read /Users/cast3dev/shared/node-reports/${NODE_TYPE}-research.md for the
   layout, fields, and field types.

2. Create cast3/elaborate/src/node-${NODE_TYPE}.scm containing:

   a. Header comment: node name, layout diagram, field descriptions,
      invariants (what type each field must be)

   b. Predicate: (${NODE_TYPE}? x)
      Returns #t if x is tagged with '${NODE_TYPE}

   c. Constructor: (make-${NODE_TYPE} field1 field2 ...)
      Builds the node. Does NOT validate (that's the validator's job).

   d. Validator: (${NODE_TYPE}-valid? x)
      Checks tag, field count, and field types. Returns #t/#f.

   e. Checked accessors: (${NODE_TYPE}-FIELD node)
      Each accessor checks (${NODE_TYPE}? node) and calls error
      if wrong type. Otherwise returns the field.

3. If the node has variants (e.g., ${NODE_TYPE}-init), include
   them in the same file with their own constructor/accessors.

## Verify

Load the file in mscheme to check for syntax errors:
  cast3/interp/ARM64_DARWIN/cast3interp eval '(load "cast3/elaborate/src/node-${NODE_TYPE}.scm")'

Commit with "cast3: create node-${NODE_TYPE}.scm (#136)"

Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>
EOF
;;

3-review)
cat > "$PROMPT_FILE" << EOF
FIRST: git fetch origin && git merge origin/csp-decomposition

DO NOT WRITE CODE (unless fixing a clear bug). Review only.

# Task: Review node-${NODE_TYPE}.scm (#136)

## Check

1. Read cast3/elaborate/src/node-${NODE_TYPE}.scm

2. Compare against the research report:
   /Users/cast3dev/shared/node-reports/${NODE_TYPE}-research.md

3. Verify:
   - All fields documented? (count matches actual usage)
   - Field types correct? (symbol vs sexp vs number)
   - Constructor argument order matches layout?
   - Validator checks all invariants?
   - Every accessor has a type check?
   - Error messages include the accessor name and the bad value?
   - No bare car/cdr in the file itself?

4. Check naming consistency:
   - Predicate: ${NODE_TYPE}?
   - Constructor: make-${NODE_TYPE}
   - Validator: ${NODE_TYPE}-valid?
   - Accessors: ${NODE_TYPE}-FIELDNAME

5. If there are problems, fix them directly.

## Verify

Load the file: cast3interp eval '(load "...")'

Commit with "cast3: review node-${NODE_TYPE}.scm (#136)" (if changes made)

Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>
EOF
;;

4-migrate)
cat > "$PROMPT_FILE" << EOF
FIRST: git fetch origin && git merge origin/csp-decomposition

# Task: Migrate all call sites to node-${NODE_TYPE}.scm (#136)

## Part 1: Producers

Find every place that constructs a '${NODE_TYPE} node:
  grep -rn "\\\`(${NODE_TYPE} \|list '${NODE_TYPE}" cast3/elaborate/src/ cast3c/src/

Replace each with (make-${NODE_TYPE} ...).

## Part 2: Consumers

Find every place that accesses fields of a '${NODE_TYPE} node via
bare car/cdr/cadr/caddr/cadddr after checking the tag:
  grep -rn "'${NODE_TYPE}" cast3/elaborate/src/ cast3c/src/

At each site, replace bare access with the named accessor:
  (${NODE_TYPE}-FIELDNAME node)

## Part 3: Load order

Ensure node-${NODE_TYPE}.scm is loaded BEFORE any file that uses it.
Check cast3c/src/setup.scm and the elaborator load sequence.
Add (load "node-${NODE_TYPE}.scm") in the right place.

## Part 4: Remove old accessors

If cast3-accessors.scm has accessors for this type (e.g.,
get-${NODE_TYPE}-name), remove them — they're superseded.

## Verify

bash cast3/scripts/verify-minimips.sh
bash cast3/scripts/verify-types.sh | tail -5

Commit with "cast3: migrate all call sites to node-${NODE_TYPE} (#136)"

Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>
EOF
;;

5-test)
cat > "$PROMPT_FILE" << EOF
FIRST: git fetch origin && git merge origin/csp-decomposition

# Task: Test node-${NODE_TYPE} migration (#136)

## Verify zero violations remain

1. No raw construction:
   grep -rn "\\\`(${NODE_TYPE} \|list '${NODE_TYPE}" cast3/elaborate/src/ cast3c/src/
   Must return ZERO hits (only make-${NODE_TYPE} allowed).

2. No bare access after tag check:
   Look for (cadr x) / (caddr x) where x was just checked as ${NODE_TYPE}.
   Must be ZERO — all must use named accessors.

3. Run full test suite:
   bash cast3/scripts/verify-minimips.sh
   bash cast3/scripts/verify-types.sh | tail -5

4. Run the validator on actual data:
   Load the compiler, compile MiniMIPS, insert a check that calls
   (${NODE_TYPE}-valid? node) on a real node produced during compilation.
   Report whether it returns #t.

## Report

If any violations remain, list them (file:line).
If tests regressed, report which ones and why.

Commit with "cast3: verify node-${NODE_TYPE} migration (#136)" (if fixes needed)

Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>
EOF
;;

6-final)
cat > "$PROMPT_FILE" << EOF
FIRST: git fetch origin && git merge origin/csp-decomposition

DO NOT WRITE CODE (unless fixing a clear bug). Final review only.

# Task: Final review — node-${NODE_TYPE} (#136)

## Checklist

1. [ ] node-${NODE_TYPE}.scm exists and is loaded in the right place
2. [ ] Zero \`(${NODE_TYPE} ...) construction outside make-${NODE_TYPE}
3. [ ] Zero bare cadr/caddr access on ${NODE_TYPE} nodes
4. [ ] Old accessors removed from cast3-accessors.scm
5. [ ] verify-minimips PASS
6. [ ] verify-types no regression
7. [ ] Validator covers all fields
8. [ ] Documentation complete (header comment describes all fields)

## If all pass

Report: "node-${NODE_TYPE} migration COMPLETE" and update
cast3/doc/node-types-migration-plan.md — mark this type as DONE.

Commit with "cast3: node-${NODE_TYPE} migration complete (#136)"

Co-Authored-By: Claude Opus 4.6 (1M context) <noreply@anthropic.com>
EOF
;;

*)
    echo "Unknown phase: $PHASE"
    echo "Valid phases: 1-research 2-build 3-review 4-migrate 5-test 6-final"
    exit 1
    ;;
esac

# ===================================================================
# Dispatch: optionally clear, then enqueue
# ===================================================================

echo "[node-type-task] Phase $PHASE for '$NODE_TYPE' -> agent $AGENT"
echo "[node-type-task] Prompt: $PROMPT_FILE"

if $CLEAR; then
    # Send /clear via the queue — enqueue it as a task that just clears
    echo "/clear" > "/tmp/prompt-clear-${AGENT}.txt"
    bash "$SCRIPT_DIR/enqueue-agent.sh" "$AGENT" "/tmp/prompt-clear-${AGENT}.txt"
fi

bash "$SCRIPT_DIR/enqueue-agent.sh" "$AGENT" "$PROMPT_FILE"

echo "[node-type-task] Enqueued for agent $AGENT"
