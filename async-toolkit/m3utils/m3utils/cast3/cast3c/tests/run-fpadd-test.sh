#!/bin/sh
# run-fpadd-test.sh — Compile FP adder through cast3c → cspc → M3, run it.
#
# Two-phase pipeline:
#   Phase 1 (mscheme): elaborate FPAddSP=FPAddGeneric(8,23) → flat-design
#                       + build Stim/Sink wrappers → write .sexp
#   Phase 2 (cast3c):  compile-design-file! → M3 → cm3 → run
#
# Test: 1.0 + 2.0 = 3.0 in IEEE 754 single precision.
#   1.0 SP = 0x3F800000 = 1065353216
#   2.0 SP = 0x40000000 = 1073741824
#   3.0 SP = 0x40400000 = 1077936128
#
# Usage:  bash cast3/cast3c/tests/run-fpadd-test.sh
# Exit:   0 = PASS, 1 = FAIL
set -eu

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export M3UTILS="${M3UTILS:-$(cd "$SCRIPT_DIR/../../.." && pwd)}"

CAST3="$M3UTILS/cast3"
CAST3FE="$CAST3/parse/ARM64_DARWIN/cast3fe"
ELAB_DIR="$CAST3/elaborate/src"
FP_DIR="$CAST3/designs/fp"
CAST3C_DIR="$CAST3/cast3c"

# Find cast3c binary
CAST3C=""
MAIN_REPO="${MAIN_REPO:-/Users/cast3dev/repo/async-toolkit/m3utils/m3utils}"
for p in "$CAST3C_DIR/ARM64_DARWIN/cast3c" "$MAIN_REPO/cast3/cast3c/ARM64_DARWIN/cast3c"; do
    [ -x "$p" 2>/dev/null ] && CAST3C="$p" && break
done
[ -n "$CAST3C" ] || { echo "FAIL: cast3c binary not found" >&2; exit 1; }

# Find mscheme
MSCHEME="$(command -v mscheme 2>/dev/null || true)"
[ -x "$MSCHEME" ] || MSCHEME="/Users/mika/cm3/install/pkg/mscheme-interactive_r/ARM64_DARWIN/mscheme"
[ -x "$MSCHEME" ] || { echo "FAIL: mscheme not found" >&2; exit 1; }

# Ensure .top
[ -f "$M3UTILS/.top" ] || echo "TOP=\"$M3UTILS\"" > "$M3UTILS/.top"

# ================================================================
# Phase 1: Elaborate + build flat-design (mscheme)
# ================================================================
echo "--- Phase 1: Elaborate FPAddSP ---"
TMPDIR="/tmp/fpadd_$$"
mkdir -p "$TMPDIR"
trap "rm -rf '$TMPDIR'" EXIT

# Parse the generic instantiation file
"$CAST3FE" "$FP_DIR/FPAddSP=FPAddGeneric.cast3" > "$TMPDIR/inst.sexp" 2>/dev/null

# Elaborate + construct multi-process design
cat > "$TMPDIR/elab.scm" << SCHEOF
(load "${ELAB_DIR}/types.scm")
(load "${ELAB_DIR}/env.scm")
(load "${ELAB_DIR}/generics.scm")
(load "${ELAB_DIR}/elab-util.scm")
(load "${ELAB_DIR}/elab-const.scm")
(load "${ELAB_DIR}/elab-resolve.scm")
(load "${ELAB_DIR}/elab-typecheck.scm")
(load "${ELAB_DIR}/elaborate.scm")
(elab-set-parser! "${CAST3FE}")
(elab-set-search-path! (list "${FP_DIR}" "."))
(elab-reset-caches!)

;; Elaborate (resolves generics: E=8, M=23)
(define *sexp* (call-with-input-file "${TMPDIR}/inst.sexp" (lambda (p) (read p))))
(define *flat* (elaborate *sexp*))

;; Extract the adder process from the flat-design
(define adder-proc
  (let loop ((items (cdr *flat*)))
    (cond ((null? items) (error "No process found in flat-design"))
          ((and (pair? (car items)) (eq? (car (car items)) 'process))
           (car items))
          (else (loop (cdr items))))))

;; Build Stim process: sends 1.0, 2.0, mode=0
(define stim-proc
  '(process "FPStim" "T"
    (ports (port "A" + (bits-type 32))
           (port "B" + (bits-type 32))
           (port "Mode" + (nat-type 0 3)))
    (chp (loop (seq
      (send (ident "A") (int-lit 1065353216))
      (send (ident "B") (int-lit 1073741824))
      (send (ident "Mode") (int-lit 0)))))))

;; Build Sink process: receives Result, prints it
(define sink-proc
  '(process "FPSink" "T"
    (ports (port "R" - (bits-type 32))
           (port "F" - (bits-type 4)))
    (chp (loop (seq
      (var-decl "v" (bits-type 32))
      (var-decl "f" (bits-type 4))
      (recv (ident "R") (ident "v"))
      (recv (ident "F") (ident "f"))
      (print (ident "v")))))))

;; Build top-level FPTest with channels and instances
(define test-proc
  '(process "FPTest" "T" (ports)
    (subcells
      (chan-decl "ca" (channel-type (bits-type 32)))
      (chan-decl "cb" (channel-type (bits-type 32)))
      (chan-decl "cm" (channel-type (nat-type 0 3)))
      (chan-decl "cr" (channel-type (bits-type 32)))
      (chan-decl "cf" (channel-type (bits-type 4)))
      (instance "stim" (named-type "FPStim") (actuals)
        (bindings (ident "ca") (ident "cb") (ident "cm")))
      (instance "adder" (named-type "FPAddSP") (actuals)
        (bindings (ident "ca") (ident "cb") (ident "cm") (ident "cr") (ident "cf")))
      (instance "sink" (named-type "FPSink") (actuals)
        (bindings (ident "cr") (ident "cf"))))))

;; Assemble flat-design
(define design (list 'flat-design stim-proc adder-proc sink-proc test-proc))

;; Write to file
(let ((p (open-output-file "${TMPDIR}/fpadd-test.sexp")))
  (write design p) (newline p) (close-output-port p))
(display "Flat-design written.\n")
SCHEOF

"$MSCHEME" -e "(load \"$TMPDIR/elab.scm\")" 2>&1 | grep -v "^$\|^ERROR: Semantic\|^ERROR: Type" | tail -3

[ -f "$TMPDIR/fpadd-test.sexp" ] || { echo "FAIL: elaboration failed" >&2; exit 1; }

# ================================================================
# Phase 2: Compile via cast3c (single session)
# ================================================================
echo "--- Phase 2: Compile via cast3c ---"
cd "$CAST3C_DIR"
# Aggressive clean: remove ALL build artifacts
rm -rf build 2>/dev/null || true
mkdir -p build/src
cp "$TMPDIR/fpadd-test.sexp" build/src/

# Write cast3c Scheme script to a file (avoids shell quoting issues)
cat > "$TMPDIR/compile.scm" << 'SCHEOF'
(load "src/setup.scm")
(cast3c-compile-design-file! "build/src/fpadd-test.sexp")

;; Generate int-type modules from .imports files
(define needed-types '())
(define seen-keys '())
(define (type-key entry) (string-append (symbol->string (car entry)) "." (number->string (cdr entry))))
(define (read-imports fn)
  (let ((data (call-with-input-file fn read)))
    (for-each (lambda (entry)
      (if (pair? entry)
        (let ((key (type-key entry)))
          (if (not (member key seen-keys))
            (begin (set! seen-keys (cons key seen-keys))
                   (set! needed-types (cons entry needed-types)))))))
      data)))
(read-imports "build/src/m3__FPAddSP.imports")
(read-imports "build/src/m3__FPStim.imports")
(read-imports "build/src/m3__FPSink.imports")
(define mkwr (FileWr.Open "build/src/int-types.mk"))
(define (mkw . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkw intf)) needed-types)
(Wr.Close mkwr)
(display "Compiled.\n")
(exit 0)
SCHEOF

M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "(load \"$TMPDIR/compile.scm\")" 2>&1 | grep "Compiled\|ERROR\|topology" | head -5

# Check if compilation produced files
if [ ! -f build/src/m3__FPAddSP.m3 ]; then
    echo "FAIL: m3__FPAddSP.m3 not generated"
    ls build/src/m3__*.m3 2>/dev/null || echo "  No M3 files generated"
    exit 1
fi

echo "Generated M3 files:"
ls build/src/m3__*.m3 2>/dev/null

# ================================================================
# Phase 3: Build m3makefile
# ================================================================
{
cat <<'MK'
import("libm3")
import("cit_util")
import("parseparams")
import("mscheme")
import("modula3scheme")
import("sstubgen")
import("cspsimlib")
import("cspgrammar")
m3_optimize("T")
interface("CspDebug")
build_generic_intf("CspChannelOps1", "CspChannelOps", [], VISIBLE)
build_generic_impl("CspChannelOps1", "CspChannelOps", ["CspDebug"])
build_generic_intf("CspCompiledScheduler1", "CspCompiledScheduler", [], VISIBLE)
build_generic_impl("CspCompiledScheduler1", "CspCompiledScheduler", ["CspDebug"])
MK
grep -v "SchemeStubs" build/src/int-types.mk 2>/dev/null || true
for f in build/src/m3__*.m3; do
    base=$(basename "$f" .m3)
    echo "$base" | grep -q "_procs" && continue
    echo "Module (\"$base\")"
done
echo 'implementation ("FPTest")'
echo 'program ("sim")'
} > build/src/m3makefile

cat > build/src/m3overrides << OV
include("$M3UTILS/m3overrides")
OV

# FPTest.m3 is generated by cast3c-write-toplevel! (from the topology)
# If it wasn't generated, the build will fail with a clear error.
# No need to create it manually.

# ================================================================
# Phase 4: Build M3
# ================================================================
echo "--- Phase 3: Build M3 ---"
cd build/src
if cm3 -override > /tmp/cm3-fpadd-$$.log 2>&1; then
    echo "M3 build OK"
else
    echo "FAIL: M3 build failed"
    grep -i "error" /tmp/cm3-fpadd-$$.log | grep -v "warning\|already\|ignoring" | head -10
    exit 1
fi
cd ../..

# ================================================================
# Phase 5: Run and check
# ================================================================
echo "--- Phase 4: Run simulator ---"
OUTPUT=$(perl -e 'alarm 30; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)
RESULT=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //' | head -1)

if [ "$RESULT" = "1077936128" ]; then
    echo "PASS: 1.0 + 2.0 = 3.0 (Result=$RESULT = 0x40400000)"
    exit 0
else
    echo "FAIL: expected 1077936128 (3.0 SP), got '$RESULT'"
    echo "$OUTPUT" | tail -10
    exit 1
fi
