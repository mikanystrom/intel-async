# cast3c Known Issues and Workarounds

## Inline S-Expression Construction in Test Scripts

**Files:** `tests/run-all-mips.sh`, `tests/run-pipeline-mips.sh`, `tests/run-fpadd-test.sh`

These scripts construct S-expression flat-designs programmatically
in Scheme (within the cast3c binary's `-e` mode) instead of using
the parser (cast3fe) and elaborator (cast3c-driver). This is because:

1. **run-all-mips.sh**: The Loader process needs runtime hex data
   (instruction memory contents) injected into its CHP body. The
   hex file is read by the shell script and emitted as `(assign
   (array-access (ident "imem") (int-lit N)) (int-lit V))` nodes.
   A parse+elaborate flow can't inject this runtime data.

2. **run-pipeline-mips.sh**: Similar to run-all-mips.sh, plus it
   needs to add a test harness (Loader + ResultSink) around the
   elaborated pipeline processes and remap external port bindings.

3. **run-fpadd-test.sh**: Substitutes generic parameters (E=8,
   M=23) in the parsed FPAddGeneric and constructs a test harness.

**Impact:** Maintenance burden — changes to the S-expression format
require updating these scripts manually. Not a correctness issue
since the scripts are tested on every run.

**Potential fix:** Create a .cast3 test harness file for each design
that the parser and elaborator can process directly. The hex data
would be loaded via an `external procedure` call to a Modula-3
function. This requires the `external` feature to be fully working.

## Hardcoded cm3 Install Paths

**Files:** Most scripts in `tests/` and `scripts/`

Scripts use `PATH="/Users/mika/cm3/install/bin:$PATH"` and similar
fallback paths. These are harmless — they add to PATH and are
skipped if the directory doesn't exist. The mscheme and cm3 binary
locations are tried in order with `command -v` first.

## Pre-Built mips-seq.sexp

**File:** `tests/mips-seq.sexp`

This is a pre-generated parser output of the sequential MIPS CPU
(MipsSeq.cast3 with all imports resolved). It's used by
run-all-mips.sh to avoid re-parsing on every test run. If the
MipsSeq design changes, this file must be manually regenerated.
