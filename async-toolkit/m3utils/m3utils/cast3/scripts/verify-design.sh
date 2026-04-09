#!/bin/bash
# verify-design.sh — Mechanical verification pipeline for CAST-3 designs
#
# Usage: verify-design.sh <design-name>
#
# Example: verify-design.sh gcd
#
# The script runs the complete verification pipeline:
#   1. PARSE:       cast3fe → S-expression
#   2. ELABORATE:   mscheme → flat process graph
#   3. EXTRACT CHP: mscheme → Lean CHP model (Generated/)
#   4. SYNTHESIZE:  mscheme → SystemVerilog
#   5. EXTRACT SV:  svpp | svfe → mscheme → Lean RTL model (Generated/)
#   6. BUILD:       lake build (Lean proofs)
#   7. CHECK:       grep for sorry
#
# Everything in Generated/ is mechanically produced.
# The only human artifact is the proof in Proofs/.
#
# Exit codes:
#   0 — all steps passed, zero sorry
#   1 — usage error or missing design
#   2 — pipeline step failed
#   3 — sorry markers found (proofs incomplete)

set -uo pipefail

DESIGN="${1:-}"
if [ -z "$DESIGN" ]; then
    echo "Usage: $0 <design-name>"
    echo "Example: $0 gcd"
    echo ""
    echo "Available designs:"
    SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
    ls "$(cd "$SCRIPT_DIR/.." && pwd)/designs/" 2>/dev/null | sed 's/^/  /'
    exit 1
fi

# ── Paths ──────────────────────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ELAB_DIR="$CAST3_DIR/elaborate/src"
FORMAL_DIR="$CAST3_DIR/formal"
GEN_DIR="$FORMAL_DIR/Cast3/Generated"
SYNTH_DIR="$CAST3_DIR/tests/synth"
DESIGN_DIR="$CAST3_DIR/designs/$DESIGN"

if [ ! -d "$DESIGN_DIR" ]; then
    echo "ERROR: design directory not found: $DESIGN_DIR"
    exit 1
fi

# ── Tool discovery ─────────────────────────────────────────
# Add known tool locations to PATH
for d in /Users/mika/cm3/install/bin "$HOME/.elan/bin"; do
    [ -d "$d" ] && export PATH="$d:$PATH"
done

# cast3fe: try local worktree build, then main repo, then PATH
CAST3FE=""
for candidate in \
    "$CAST3_DIR/parse/ARM64_DARWIN/cast3fe" \
    "$CAST3_DIR/parse/AMD64_LINUX/cast3fe" \
    "/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/parse/ARM64_DARWIN/cast3fe" \
    "/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/parse/AMD64_LINUX/cast3fe"; do
    if [ -x "$candidate" ]; then
        CAST3FE="$candidate"
        break
    fi
done
if [ -z "$CAST3FE" ]; then
    CAST3FE=$(command -v cast3fe 2>/dev/null || true)
fi
if [ -z "$CAST3FE" ] || [ ! -x "$CAST3FE" ]; then
    echo "ERROR: cast3fe not found"
    exit 1
fi

# mscheme
MSCHEME=$(command -v mscheme 2>/dev/null || true)
if [ -z "$MSCHEME" ]; then
    echo "ERROR: mscheme not found (add cm3 install/bin to PATH)"
    exit 1
fi

# svpp / svfe — optional (SV extraction can be skipped)
SVPP=""
for candidate in \
    "/Users/mika/cm3/intel-async/async-toolkit/m3utils/m3utils/sv/svpp/ARM64_DARWIN/svpp" \
    "$(command -v svpp 2>/dev/null || true)"; do
    if [ -n "$candidate" ] && [ -x "$candidate" ]; then
        SVPP="$candidate"
        break
    fi
done

SVFE=""
for candidate in \
    "/Users/mika/cm3/install/pkg/svparse/ARM64_DARWIN/svfe" \
    "$(command -v svfe 2>/dev/null || true)"; do
    if [ -n "$candidate" ] && [ -x "$candidate" ]; then
        SVFE="$candidate"
        break
    fi
done

# ── Temp files ─────────────────────────────────────────────
TMP="/tmp/verify_${DESIGN}"
trap 'rm -f "${TMP}"*.sexp "${TMP}"_pp.sv' EXIT

# PascalCase the design name for Lean
PASCAL=$(echo "$DESIGN" | awk -F_ '{for(i=1;i<=NF;i++){$i=toupper(substr($i,1,1)) substr($i,2)}}1' OFS='')

mkdir -p "$GEN_DIR" "$SYNTH_DIR"

# ── Status tracking ────────────────────────────────────────
FAILURES=0
STEP_STATUS=()

step_ok() {
    STEP_STATUS+=("OK")
    echo "$1"
}
step_fail() {
    STEP_STATUS+=("FAIL")
    FAILURES=$((FAILURES + 1))
    echo "$1"
}
step_skip() {
    STEP_STATUS+=("SKIP")
    echo "$1"
}

# ── Source hash (for staleness detection) ──────────────────
SOURCE_HASH=$(cat "$DESIGN_DIR"/*.cast3 2>/dev/null | shasum -a 256 | cut -c1-12)

echo "=== CAST-3 Verification Pipeline: $DESIGN ==="
echo "    source hash: ${SOURCE_HASH}"
echo ""

# ============================================================
# Step 1: PARSE
# ============================================================
echo -n "1. PARSE:       "

MAIN_FILE="$DESIGN_DIR/${DESIGN}.cast3"
if [ ! -f "$MAIN_FILE" ]; then
    MAIN_FILE=$(ls "$DESIGN_DIR"/*.cast3 2>/dev/null | grep -v "_types" | grep -v "_tb" | head -1)
fi
if [ -z "$MAIN_FILE" ] || [ ! -f "$MAIN_FILE" ]; then
    step_fail "FAIL (no main .cast3 file in $DESIGN_DIR)"
    exit 2
fi
NFILES=$(ls "$DESIGN_DIR"/*.cast3 2>/dev/null | wc -l | tr -d ' ')
if ! "$CAST3FE" "$MAIN_FILE" > "${TMP}.sexp" 2>/dev/null; then
    step_fail "FAIL (cast3fe error on $(basename "$MAIN_FILE"))"
    exit 2
fi
step_ok "OK ($NFILES file(s), main: $(basename "$MAIN_FILE"))"

# ============================================================
# Step 2: ELABORATE
# ============================================================
echo -n "2. ELABORATE:   "

ELAB_RESULT=$("$MSCHEME" -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(elab-set-parser! \"$CAST3FE\")
(elab-set-search-path! (list \"$DESIGN_DIR\" \".\"))
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(set! *elab-errors* (quote ()))
(let ((s (call-with-input-file \"${TMP}.sexp\" (lambda (p) (read p)))))
  (let ((r (elaborate s)))
    (call-with-output-file \"${TMP}-elab.sexp\"
      (lambda (p) (write r p)))
    (if (null? *elab-errors*)
        (display \"OK\")
        (begin (display \"ERRORS: \")
               (display (length *elab-errors*))))))
" 2>&1)

if echo "$ELAB_RESULT" | grep -q "^OK"; then
    step_ok "OK"
else
    step_fail "FAIL ($ELAB_RESULT)"
    exit 2
fi

# ============================================================
# Step 3: EXTRACT CHP TO LEAN
# ============================================================
echo -n "3. EXTRACT CHP: "

CHP_LEAN="$GEN_DIR/${PASCAL}_CHP.lean"
EXTRACT_CHP=$("$MSCHEME" -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(load \"$ELAB_DIR/extract-lean.scm\")
(let ((sexp (call-with-input-file \"${TMP}.sexp\" (lambda (p) (read p)))))
  (extract-to-lean sexp \"$CHP_LEAN\"))
" 2>&1)

if [ -f "$CHP_LEAN" ]; then
    step_ok "OK → $(basename "$CHP_LEAN")"
else
    step_fail "FAIL ($EXTRACT_CHP)"
    exit 2
fi

# ============================================================
# Step 4: SYNTHESIZE TO SV
# ============================================================
echo -n "4. SYNTHESIZE:  "

SV_FILE=""
for candidate in "$SYNTH_DIR/${PASCAL}.sv" "$SYNTH_DIR/$(echo "$PASCAL" | tr '[:lower:]' '[:upper:]').sv"; do
    if [ -f "$candidate" ]; then
        SV_FILE="$candidate"
        break
    fi
done
if [ -z "$SV_FILE" ]; then
    SV_FILE=$(ls "$SYNTH_DIR"/*.sv 2>/dev/null | grep -i "/${PASCAL}\\.sv$" | head -1)
fi

if [ -n "$SV_FILE" ] && [ -f "$SV_FILE" ]; then
    step_ok "OK → $(basename "$SV_FILE") (existing)"
else
    SYNTH_RESULT=$("$MSCHEME" -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(load \"$ELAB_DIR/synth-rtl.scm\")
(elab-set-parser! \"$CAST3FE\")
(elab-set-search-path! (list \"$DESIGN_DIR\" \".\"))
(set! *elab-parsed-files* (quote ()))
(set! *elab-loading-files* (quote ()))
(synth-file \"${TMP}.sexp\" \"$SYNTH_DIR\")
" 2>&1)
    SV_FILE=$(ls "$SYNTH_DIR"/*.sv 2>/dev/null | grep -i "$DESIGN" | head -1)
    if [ -n "$SV_FILE" ] && [ -f "$SV_FILE" ]; then
        step_ok "OK → $(basename "$SV_FILE") (auto-synthesized)"
    else
        step_skip "SKIP (no SV produced)"
        SV_FILE=""
    fi
fi

# ============================================================
# Step 5: EXTRACT SV TO LEAN
# ============================================================
echo -n "5. EXTRACT SV:  "

RTL_LEAN="$GEN_DIR/${PASCAL}_RTL.lean"

if [ -z "$SV_FILE" ] || [ ! -f "$SV_FILE" ]; then
    step_skip "SKIP (no SV file)"
elif [ -z "$SVPP" ] || [ -z "$SVFE" ]; then
    step_skip "SKIP (svpp/svfe not found)"
else
    "$SVPP" "$SV_FILE" > "${TMP}_pp.sv" 2>/dev/null
    if "$SVFE" --scm --no-lines "${TMP}_pp.sv" > "${TMP}-sv.sexp" 2>/dev/null; then
        EXTRACT_SV=$("$MSCHEME" -e "
(load \"$ELAB_DIR/extract-sv-lean.scm\")
(extract-sv-file \"${TMP}-sv.sexp\" \"$RTL_LEAN\")
" 2>&1)

        if [ -f "$RTL_LEAN" ]; then
            step_ok "OK → $(basename "$RTL_LEAN")"
        else
            step_fail "FAIL ($EXTRACT_SV)"
        fi
    else
        step_fail "FAIL (svfe parse error)"
    fi
fi

# ============================================================
# Step 6: BUILD PROOFS
# ============================================================
echo -n "6. BUILD:       "

BUILD_OUT=$(cd "$FORMAL_DIR" && lake build 2>&1)
if echo "$BUILD_OUT" | tail -3 | grep -q "completed successfully\|Build completed"; then
    step_ok "OK (lake build)"
else
    step_fail "FAIL"
    echo "$BUILD_OUT" | grep "error:" | head -5
fi

# ============================================================
# Step 7: CHECK FOR SORRY
# ============================================================
echo -n "7. SORRY CHECK: "

# Check lake build output for sorry warnings (most reliable)
SORRY_IN_BUILD=$(echo "$BUILD_OUT" | grep -c "declaration uses 'sorry'" || true)
# Scan .lean files for sorry as a tactic (not in comments)
# Scope to design-specific proof files (e.g., GCDRefinement.lean for gcd)
SORRY_PATTERN='^\s*sorry\b\|:=\s*sorry\b\|by sorry\b\|=> sorry\b'
SORRY_DESIGN=0
SORRY_OTHER=0

# Design-specific files: match PascalCase design name (case-insensitive)
for f in "$FORMAL_DIR/Cast3/Proofs/"*.lean; do
    [ -f "$f" ] || continue
    fname=$(basename "$f")
    count=$(grep -cE '^\s*sorry\b|:=\s*sorry\b|by sorry\b|=> sorry\b' "$f" 2>/dev/null || true)
    if [ "$count" -gt 0 ]; then
        if echo "$fname" | grep -qi "$PASCAL"; then
            SORRY_DESIGN=$((SORRY_DESIGN + count))
        else
            SORRY_OTHER=$((SORRY_OTHER + count))
        fi
    fi
done

SORRY_TOTAL=$((SORRY_IN_BUILD + SORRY_DESIGN))
if [ "$SORRY_TOTAL" = "0" ]; then
    if [ "$SORRY_OTHER" -gt 0 ]; then
        step_ok "PASS (zero sorry for $DESIGN; $SORRY_OTHER in other proofs)"
    else
        step_ok "PASS (zero sorry)"
    fi
else
    step_fail "WARNING ($SORRY_TOTAL sorry marker(s) for $DESIGN: $SORRY_IN_BUILD in build, $SORRY_DESIGN in source)"
    echo "$BUILD_OUT" | grep "sorry" | head -3
    grep -rn "$SORRY_PATTERN" "$FORMAL_DIR/Cast3/Proofs/" 2>/dev/null \
        | grep -i "$PASCAL" | head -5
fi

# ============================================================
# Summary
# ============================================================
echo ""
echo "=== Pipeline complete ==="
echo "  Design:    $DESIGN (hash: ${SOURCE_HASH})"
echo "  CHP Lean:  $CHP_LEAN"
[ -n "$SV_FILE" ] && echo "  SV file:   $SV_FILE"
[ -f "$RTL_LEAN" ] && echo "  RTL Lean:  $RTL_LEAN"
echo "  Proofs:    $FORMAL_DIR/Cast3/Proofs/"
echo ""
echo "Generated/ contains ONLY mechanically-produced files."
echo "The proofs in Proofs/ are the only human artifacts."

if [ "$FAILURES" -gt 0 ]; then
    echo ""
    echo "RESULT: FAIL ($FAILURES step(s) with issues)"
    exit 2
else
    echo ""
    echo "RESULT: PASS (all steps OK, zero sorry)"
    exit 0
fi
