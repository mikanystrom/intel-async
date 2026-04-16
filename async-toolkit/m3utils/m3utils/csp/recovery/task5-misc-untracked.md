# Task 5 — miscellaneous untracked files (triage)

Not crash-related, probably not urgent, but they're sitting in
the working tree and will muddy the next `git status`.

## Dining philosophers `.scm` test outputs

```
src/tests/sys/DiningDet_46_Fork.scm
src/tests/sys/DiningDet_46_Phil.scm
src/tests/sys/DiningEightDet_46_Fork.scm
src/tests/sys/DiningEightDet_46_Phil.scm
src/tests/sys/DiningThreeAsym_46_Fork.scm
src/tests/sys/DiningThreeAsym_46_ForkRev.scm
src/tests/sys/DiningThreeAsym_46_Phil.scm
```

Seven files, all dated 2026-03-15, each ~1.5 KB. These look
like regenerated cspfe `--scm` outputs for existing dining
philosophers test inputs (Det, EightDet, ThreeAsym variants).

**The `_46_` infix** is almost certainly a cspfe version tag
(4.6?) — check whether the existing committed fixtures have a
different version suffix and whether these supersede them or
sit alongside.

### TODO

1. Diff each against any existing committed counterpart:
   `git log --all -- src/tests/sys/Dining*`
2. If they're regenerated against a newer cspfe and the old
   ones are stale, commit these and delete the old. If they're
   a new version tag kept in parallel, commit as-is.
3. Decide whether Task 1's cspfe fix (which changes the Scheme
   output format for any CSP with functions or structs) will
   *again* change these files once the fix lands. If the
   dining philosophers inputs contain no functions/structs,
   they're unaffected. If they do, wait until after Task 1 to
   regenerate and commit.

## `.claude/` untracked

`git status` shows `../../../../.claude/` (at the repo root,
four levels up from cwd). That's the user-local Claude state
directory. Should be in `.gitignore` at the top level of
whichever repo it's sitting inside. Not code, don't commit.
