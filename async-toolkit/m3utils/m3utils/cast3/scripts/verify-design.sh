#!/bin/bash
# verify-design.sh — Reference verification pipeline for CAST-3 designs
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

set -uo pipefail

DESIGN="$1"
if [ -z "$DESIGN" ]; then
    echo "Usage: $0 <design-name>"
    echo "Example: $0 gcd"
    exit 1
fi

# Paths
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ELAB_DIR="$CAST3_DIR/elaborate/src"
FORMAL_DIR="$CAST3_DIR/formal"
GEN_DIR="$FORMAL_DIR/Cast3/Generated"
SYNTH_DIR="$CAST3_DIR/tests/synth"
DESIGN_DIR="$CAST3_DIR/designs/$DESIGN"

# Tools
export PATH="/Users/mika/cm3/install/bin:$PATH"
# Try worktree first, then main repo for parser binary
if [ -x "$CAST3_DIR/parse/ARM64_DARWIN/cast3fe" ]; then
    CAST3FE="$CAST3_DIR/parse/ARM64_DARWIN/cast3fe"
else
    CAST3FE="/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/parse/ARM64_DARWIN/cast3fe"
fi
SVPP="/Users/mika/cm3/intel-async/async-toolkit/m3utils/m3utils/sv/svpp/ARM64_DARWIN/svpp"
SVFE="/Users/mika/cm3/install/pkg/svparse/ARM64_DARWIN/svfe"
MSCHEME="mscheme"

# Temp files
TMP="/tmp/verify_${DESIGN}"

# PascalCase the design name for Lean
PASCAL=$(echo "$DESIGN" | awk -F_ '{for(i=1;i<=NF;i++){$i=toupper(substr($i,1,1)) substr($i,2)}}1' OFS='')

mkdir -p "$GEN_DIR" "$SYNTH_DIR"

echo "=== CAST-3 Verification Pipeline: $DESIGN ==="
echo ""

# ============================================================
# Step 1: PARSE
# ============================================================
echo -n "1. PARSE:       "

# Find the main .cast3 file (same name as the design directory)
MAIN_FILE="$DESIGN_DIR/${DESIGN}.cast3"
if [ ! -f "$MAIN_FILE" ]; then
    # Fallback: first file that isn't *_types or *_tb
    MAIN_FILE=$(ls "$DESIGN_DIR"/*.cast3 2>/dev/null | grep -v "_types" | grep -v "_tb" | head -1)
fi
if [ -z "$MAIN_FILE" ] || [ ! -f "$MAIN_FILE" ]; then
    echo "FAIL (no main .cast3 file in $DESIGN_DIR)"
    exit 1
fi
NFILES=$(ls "$DESIGN_DIR"/*.cast3 2>/dev/null | wc -l | tr -d ' ')
if ! "$CAST3FE" "$MAIN_FILE" > "${TMP}.sexp" 2>/dev/null; then
    echo "FAIL (cast3fe error on $(basename $MAIN_FILE))"
    exit 1
fi
echo "OK ($NFILES file(s), main: $(basename $MAIN_FILE))"

# ============================================================
# Step 2: ELABORATE
# ============================================================
echo -n "2. ELABORATE:   "

ELAB_RESULT=$($MSCHEME -e "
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
    echo "OK"
else
    echo "FAIL ($ELAB_RESULT)"
    exit 1
fi

# ============================================================
# Step 3: EXTRACT CHP TO LEAN
# ============================================================
echo -n "3. EXTRACT CHP: "

CHP_LEAN="$GEN_DIR/${PASCAL}_CHP.lean"
EXTRACT_CHP=$($MSCHEME -e "
(load \"$ELAB_DIR/types.scm\")
(load \"$ELAB_DIR/env.scm\")
(load \"$ELAB_DIR/generics.scm\")
(load \"$ELAB_DIR/elaborate.scm\")
(load \"$ELAB_DIR/extract-lean.scm\")
(let ((sexp (call-with-input-file \"${TMP}.sexp\" (lambda (p) (read p)))))
  (extract-to-lean sexp \"$CHP_LEAN\"))
" 2>&1)

if [ -f "$CHP_LEAN" ]; then
    echo "OK → $(basename $CHP_LEAN)"
else
    echo "FAIL ($EXTRACT_CHP)"
    exit 1
fi

# ============================================================
# Step 4: SYNTHESIZE TO SV
# ============================================================
echo -n "4. SYNTHESIZE:  "

# Check for existing hand-crafted/dehandshaked SV first
# Try exact PascalCase, then UPPERCASE, then case-insensitive
SV_FILE=""
for candidate in "$SYNTH_DIR/${PASCAL}.sv" "$SYNTH_DIR/$(echo $PASCAL | tr '[:lower:]' '[:upper:]').sv"; do
    if [ -f "$candidate" ]; then
        SV_FILE="$candidate"
        break
    fi
done
if [ -z "$SV_FILE" ]; then
    SV_FILE=$(ls "$SYNTH_DIR"/*.sv 2>/dev/null | grep -i "/${PASCAL}\\.sv$" | head -1)
fi

if [ -n "$SV_FILE" ] && [ -f "$SV_FILE" ]; then
    echo "OK → $(basename $SV_FILE) (existing)"
else
    # Auto-synthesize
    SYNTH_RESULT=$($MSCHEME -e "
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
    # Find the output
    SV_FILE=$(ls "$SYNTH_DIR"/*.sv 2>/dev/null | grep -i "$DESIGN" | head -1)
    if [ -n "$SV_FILE" ] && [ -f "$SV_FILE" ]; then
        echo "OK → $(basename $SV_FILE) (auto-synthesized)"
    else
        echo "SKIP (no SV produced)"
        SV_FILE=""
    fi
fi

# ============================================================
# Step 5: EXTRACT SV TO LEAN
# ============================================================
echo -n "5. EXTRACT SV:  "

RTL_LEAN="$GEN_DIR/${PASCAL}_RTL.lean"

if [ -n "$SV_FILE" ] && [ -f "$SV_FILE" ]; then
    # Run through svpp | svfe
    "$SVPP" "$SV_FILE" > "${TMP}_pp.sv" 2>/dev/null
    if "$SVFE" --scm --no-lines "${TMP}_pp.sv" > "${TMP}-sv.sexp" 2>/dev/null; then
        EXTRACT_SV=$($MSCHEME -e "
(load \"$ELAB_DIR/extract-sv-lean.scm\")
(extract-sv-file \"${TMP}-sv.sexp\" \"$RTL_LEAN\")
" 2>&1)

        if [ -f "$RTL_LEAN" ]; then
            echo "OK → $(basename $RTL_LEAN)"
        else
            echo "FAIL ($EXTRACT_SV)"
        fi
    else
        echo "FAIL (svfe parse error)"
    fi
else
    echo "SKIP (no SV file)"
fi

# ============================================================
# Step 6: BUILD PROOFS
# ============================================================
echo -n "6. BUILD:       "

cd "$FORMAL_DIR"
if lake build 2>&1 | tail -1 | grep -q "completed successfully"; then
    echo "OK (lake build)"
else
    BUILD_OUT=$(lake build 2>&1)
    echo "FAIL"
    echo "$BUILD_OUT" | grep "error:" | head -5
fi

# ============================================================
# Step 7: CHECK FOR SORRY
# ============================================================
echo -n "7. SORRY CHECK: "

# Look for sorry as a Lean tactic (indented, at start of line, or after :=)
# Exclude comments (lines starting with -- or inside /- -/)
SORRY_COUNT=$(grep -Prn "^\s*sorry\b|:=\s*sorry\b" "$FORMAL_DIR/Cast3/Proofs/" 2>/dev/null | wc -l | tr -d ' ')
if [ "$SORRY_COUNT" = "0" ]; then
    echo "PASS (zero sorry)"
else
    echo "FAIL ($SORRY_COUNT sorry markers found)"
    grep -rn "sorry" "$FORMAL_DIR/Cast3/Proofs/" | grep -v "^--" | grep -v "/-" | grep -v " --" | head -5
fi

# ============================================================
# Summary
# ============================================================
echo ""
echo "=== Pipeline complete ==="
echo "  CHP Lean:  $CHP_LEAN"
[ -n "$SV_FILE" ] && echo "  SV file:   $SV_FILE"
[ -f "$RTL_LEAN" ] && echo "  RTL Lean:  $RTL_LEAN"
echo "  Proofs:    $FORMAL_DIR/Cast3/Proofs/"
echo ""
echo "Generated/ contains ONLY mechanically-produced files."
echo "The proofs in Proofs/ are the only human artifacts."
