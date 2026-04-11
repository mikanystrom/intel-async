# Housekeeping Audit — 2026-04-11

**Agent**: A

---

## 1. recovery/ directory

**Finding**: Does not exist on `cast3-agent-a`.  Either it was
cleaned up earlier or existed only on another branch.

**Action**: None needed.

## 2. csp/cspparse/CSPFE_BUG.md

**Finding**: Does not exist on this branch.  May have been on a
different working tree or was merged and deleted.

**Action**: None needed.

## 3. .top file setup

**Finding**: Both `.top` files exist on disk (root and
`cast3/parse/src/`) but are not tracked in git (correct — they
contain absolute paths).  The top-level `Makefile` generates
the root `.top` via `make .top`.  No script existed to generate
the parser subdirectory `.top` for standalone `cm3 -override`
builds.

**Action**: Created `cast3/scripts/setup-build.sh` — a small
helper that generates both `.top` files.  Committed.

## 4. Agent infrastructure scripts

**Finding**: `cast3/AGENTS.md`, `dispatch-agent.sh`,
`enqueue-agent.sh`, `queue-runner.sh`, `queue-status.sh`, and
`queue-clear.sh` do not exist on this branch.  These were
mentioned in the task prompt but were never created.

**Action**: None — these are future infrastructure, not existing
work that needs committing.

The scripts that DO exist under `cast3/scripts/` are all tracked:
`dag-scheduler.sh`, `run-harness-test.sh`, `run-interp-tests.sh`,
`run-interp.sh`, `run-minimips-test.sh`, `run-pipeline-test.sh`,
`tmux-agents.sh`, `verify-design.sh`,
`verify-port-keyword-regression.sh`.

## 5. Working tree status

The working tree is clean except for:
- `cast3/elaborate/src/synth-rtl.scm` — modified (not by this agent)
- `cast3/formal/.lake/` — build artifacts (gitignored)

No untracked `.cast3`, `.scm`, `.lean`, or `.md` files.

## 6. Regression gate

Not run (no functional changes made — docs and scripts only).
