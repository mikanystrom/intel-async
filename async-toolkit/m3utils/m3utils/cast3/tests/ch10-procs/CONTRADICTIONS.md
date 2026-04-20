# Contradictions Found: ch10-procs

Date: April 20, 2026
Agent: C

## 1. External Task

**Manual says** (§10.4, line 1568): "External tasks (with port
access) are legal but the foreign implementation must interact
with the channel runtime."

**Parser rejects**: `external task dump(-L : port nat[8]) : nat;`
with "syntax error near 'task'" at ExtTask.cast3 line 2.

**Grammar**: The current grammar has no `ext_task` or
`ext_task_void` production. Only `ext_proc` and `ext_proc_bind`
exist for external declarations.

**Status**: Parser disagrees with manual. Per AGENTS.md: "If the
parser disagrees with the manual, fix the parser." The grammar
needs `ext_task` and `ext_task_void` productions added.

**Impact**: ExtTask.cast3 cannot be fixed without grammar changes.
Left as-is (parse failure expected until grammar is fixed).
