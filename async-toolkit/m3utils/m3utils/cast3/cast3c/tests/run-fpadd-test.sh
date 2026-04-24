#!/bin/sh -x
# run-fpadd-test.sh — Compile FP adder through cast3c -> cspc -> M3 and run it.
#
# Two-phase pipeline:
#   Phase 1 (cast3c binary): parse FPAddGeneric.cast3, substitute E=8 M=23,
#     build flat-design (Stim + FPAddSP + Sink + FPTest top), compile to M3,
#     generate int-types.
#   Phase 2 (cm3): build M3 binary and run.
#
# Test: 1.0 + 2.0 = 3.0 in IEEE 754 single precision.
#   1.0 SP = 0x3F800000 = 1065353216
#   2.0 SP = 0x40000000 = 1073741824
#   3.0 SP = 0x40400000 = 1077936128
#
# Usage:  bash cast3/cast3c/tests/run-fpadd-test.sh
# Exit:   0 = PASS, 1 = FAIL
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export M3UTILS="${M3UTILS:-$(cd "$SCRIPT_DIR/../../.." && pwd)}"

CAST3C_DIR="$M3UTILS/cast3/cast3c"
FP_DIR="$M3UTILS/cast3/designs/fp"
CAST3FE="$M3UTILS/cast3/parse/ARM64_DARWIN/cast3fe"

# ================================================================
# Locate tools
# ================================================================

# Find compiled cast3c binary (M3 program with embedded mscheme + cspc).
# Check worktree first, then main repo checkout, then PATH.
CAST3C=""
MAIN_REPO="${MAIN_REPO:-/Users/cast3dev/repo/async-toolkit/m3utils/m3utils}"
for p in \
    "$CAST3C_DIR/ARM64_DARWIN/cast3c" \
    "$CAST3C_DIR/AMD64_LINUX/cast3c" \
    "$MAIN_REPO/cast3/cast3c/ARM64_DARWIN/cast3c" \
    "$MAIN_REPO/cast3/cast3c/AMD64_LINUX/cast3c" \
    "$(command -v cast3c 2>/dev/null)"; do
    if [ -x "$p" 2>/dev/null ]; then CAST3C="$p"; break; fi
done
if [ -z "$CAST3C" ]; then
    echo "ERROR: cast3c binary not found. Build: cd $CAST3C_DIR/src && cm3 -override" >&2
    exit 1
fi

# Ensure .top file exists (needed by m3overrides).
# Point to the main repo where M3 packages are built, not the worktree.
if [ ! -f "$M3UTILS/.top" ]; then
    if [ -f "$MAIN_REPO/.top" ]; then
        cp "$MAIN_REPO/.top" "$M3UTILS/.top"
    else
        echo "TOP=\"$M3UTILS\"" > "$M3UTILS/.top"
    fi
fi

# ================================================================
# CLEAN: remove ALL build artifacts from previous run
# ================================================================
cd "$CAST3C_DIR"
# Clean build directory thoroughly (cast3c hardcodes build/src/)
rm -rf build/src build/ARM64_DARWIN 2>/dev/null
find build -name "*.m3" -o -name "*.i3" -o -name "*.imports" -o -name "*.sexp" 2>/dev/null | xargs rm -f 2>/dev/null
mkdir -p build/src

# ================================================================
# Step 0: Parse FPAddGeneric.cast3
# ================================================================
"$CAST3FE" "$FP_DIR/FPAddGeneric.cast3" > build/src/fpadd-parsed.sexp 2>/dev/null

echo "--- Compiling FPAddSP test ---"

# ================================================================
# Step 1: Generate flat-design, compile to M3, generate int types
# ================================================================
#
# Inside the cast3c binary (which has embedded mscheme + cspc):
#   - Read the parsed sexp
#   - Extract type-defs, func-defs, const-defs (needed by the compiler)
#   - Substitute generic parameters E=8, M=23
#   - Extract ports and chp body from the process
#   - Build 3 leaf processes (Stim, FPAddSP, Sink) + 1 top (FPTest)
#   - Write flat-design to fpadd-test.sexp
#   - Call cast3c-compile-design-file! (compiles each process to M3)
#   - Collect .imports files, generate int-types.mk
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(define fpadd-sexp (call-with-input-file \"build/src/fpadd-parsed.sexp\" read))

;; ---- Extract type-defs, func-defs, const-defs from the parsed file ----
;; These must be included in the flat-design so the compiler can resolve
;; type and constant references within the process body.
(define (extract-defs sexp tag)
  (cond ((not (pair? sexp)) (quote ()))
        ((eq? (car sexp) tag) (list sexp))
        (else (apply append (map (lambda (s) (extract-defs s tag)) (cdr sexp))))))
(define type-defs (extract-defs fpadd-sexp (quote type-def)))
(define func-defs (extract-defs fpadd-sexp (quote func-def)))
(define const-defs (extract-defs fpadd-sexp (quote const-def)))

;; ---- Substitute generic parameters E=8, M=23 ----
(define (subst sexp)
  (cond ((not (pair? sexp)) sexp)
        ((and (eq? (car sexp) (quote ident)) (equal? (cadr sexp) \"E\")) (quote (int-lit 8)))
        ((and (eq? (car sexp) (quote ident)) (equal? (cadr sexp) \"M\")) (quote (int-lit 23)))
        (else (map subst sexp))))

;; ---- Extract ports from interface process-type ----
(define (find-ports sexp)
  (cond ((not (pair? sexp)) (quote ()))
        ((eq? (car sexp) (quote process-type))
         (filter (lambda (x) (and (pair? x) (eq? (car x) (quote port)))) (cdr sexp)))
        (else (apply append (map find-ports (cdr sexp))))))

;; ---- Extract chp body (the (chp ...) node) ----
(define (find-chp sexp)
  (cond ((not (pair? sexp)) #f)
        ((eq? (car sexp) (quote chp)) sexp)
        (else (let loop ((items (cdr sexp)))
                (if (null? items) #f
                    (or (find-chp (car items)) (loop (cdr items))))))))

;; ---- Extract module name (from (module \"Name\" ...) node) ----
(define mod-name #f)
(define (find-module-name sexp)
  (cond ((not (pair? sexp)) #f)
        ((eq? (car sexp) (quote module)) (set! mod-name (cadr sexp)))
        (else (for-each (lambda (c) (if (pair? c) (find-module-name c))) (cdr sexp)))))
(find-module-name fpadd-sexp)

(define ports (subst (find-ports fpadd-sexp)))
(define chp-body (subst (find-chp fpadd-sexp)))

;; ---- Stimulus: sends A=1.0(SP), B=2.0(SP), Mode=0(RNE) ----
;; FP ports: A- bits[32], B- bits[32], Mode- nat[0..3]
;; Stim is a source process with + ports (it sends)
(define stim-proc
  (list (quote process) \"Stim\" \"T\"
    (list (quote ports)
      (list (quote port) \"A\" (quote +) (quote (bits-type (int-lit 32))))
      (list (quote port) \"B\" (quote +) (quote (bits-type (int-lit 32))))
      (list (quote port) \"Mode\" (quote +) (quote (nat-type (int-lit 0) (int-lit 3)))))
    (list (quote chp)
      (list (quote loop)
        (list (quote seq)
          (list (quote send) (quote (ident \"A\")) (quote (int-lit 1065353216)))
          (list (quote send) (quote (ident \"B\")) (quote (int-lit 1073741824)))
          (list (quote send) (quote (ident \"Mode\")) (quote (int-lit 0))))))))

;; ---- Sink: receives Result and Flags, prints result ----
;; FP ports: Result+ bits[32], Flags+ bits[4]
;; Sink is a receiver process with - ports
(define sink-proc
  (list (quote process) \"Sink\" \"T\"
    (list (quote ports)
      (list (quote port) \"R\" (quote -) (quote (bits-type (int-lit 32))))
      (list (quote port) \"F\" (quote -) (quote (bits-type (int-lit 4)))))
    (list (quote chp)
      (list (quote loop)
        (list (quote seq)
          (list (quote var-decl) \"v\" (quote (bits-type (int-lit 32))))
          (list (quote var-decl) \"f\" (quote (bits-type (int-lit 4))))
          (list (quote recv) (quote (ident \"R\")) (quote (ident \"v\")))
          (list (quote recv) (quote (ident \"F\")) (quote (ident \"f\")))
          (list (quote print) (quote (ident \"v\"))))))))

;; ---- FPAddSP: the adder process with substituted parameters ----
(define fpadd-proc
  (list (quote process) \"FPAddSP\" \"T\" (cons (quote ports) ports) chp-body))

;; ---- Top-level wiring: FPTest connects Stim -> FPAddSP -> Sink ----
;; Channels:
;;   ca: bits[32] (A port)
;;   cb: bits[32] (B port)
;;   cm: nat[0..3] (Mode port)
;;   cr: bits[32] (Result port)
;;   cf: bits[4]  (Flags port)
(define top-proc
  (list (quote process) \"FPTest\" \"T\" (list (quote ports))
    (list (quote subcells)
      (list (quote chan-decl) \"ca\" (quote (channel-type (bits-type (int-lit 32)))))
      (list (quote chan-decl) \"cb\" (quote (channel-type (bits-type (int-lit 32)))))
      (list (quote chan-decl) \"cm\" (quote (channel-type (nat-type (int-lit 0) (int-lit 3)))))
      (list (quote chan-decl) \"cr\" (quote (channel-type (bits-type (int-lit 32)))))
      (list (quote chan-decl) \"cf\" (quote (channel-type (bits-type (int-lit 4)))))
      (list (quote instance) \"stim\" (quote (named-type \"Stim\")) (quote (actuals))
            (list (quote bindings) (quote (ident \"ca\")) (quote (ident \"cb\")) (quote (ident \"cm\"))))
      (list (quote instance) \"adder\" (quote (named-type \"FPAddSP\")) (quote (actuals))
            (list (quote bindings) (quote (ident \"ca\")) (quote (ident \"cb\")) (quote (ident \"cm\"))
                                   (quote (ident \"cr\")) (quote (ident \"cf\"))))
      (list (quote instance) \"sink\" (quote (named-type \"Sink\")) (quote (actuals))
            (list (quote bindings) (quote (ident \"cr\")) (quote (ident \"cf\")))))))

;; ---- Assemble flat-design with type/func/const defs ----
(define flat-design
  (append (list (quote flat-design)) type-defs func-defs const-defs
    (list stim-proc fpadd-proc sink-proc top-proc)))

(let ((p (open-output-file \"build/src/fpadd-test.sexp\")))
  (write flat-design p) (newline p) (close-output-port p))

;; ---- Compile all processes to M3 ----
(cast3c-compile-design-file! \"build/src/fpadd-test.sexp\")

;; ---- Generate int-type modules (deduplicated across all .imports) ----
(define needed-types (quote ()))
(define (type-key entry)
  (string-append (symbol->string (car entry)) \".\" (number->string (cdr entry))))
(define seen-keys (quote ()))
(define (read-imports-file fn)
  (let ((data (call-with-input-file fn read)))
    (for-each (lambda (entry)
      (if (pair? entry)
          (let ((key (type-key entry)))
            (if (not (member key seen-keys))
                (begin
                  (set! seen-keys (cons key seen-keys))
                  (set! needed-types (cons entry needed-types)))))))
      data)))
(for-each read-imports-file
  (list \"build/src/m3__FPAddSP.imports\"
        \"build/src/m3__Stim.imports\"
        \"build/src/m3__Sink.imports\"))
(define mkwr (FileWr.Open \"build/src/int-types.mk\"))
(define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
(Wr.Close mkwr)
(display \"Generated int types from imports.\") (newline)
(exit 0)
" 2>&1 | grep "Generated\|ERROR\|error\|int-types" || echo "  gen failed"

# Check if cast3c produced the expected files
if [ ! -f build/src/m3__FPAddSP.m3 ]; then
    echo "FAIL — cast3c compilation: m3__FPAddSP.m3 not generated"
    exit 1
fi

# ================================================================
# Step 2: Build m3makefile (with deduplicated int types)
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
# Include int types without SchemeStubs (already deduplicated)
grep -v "SchemeStubs" build/src/int-types.mk 2>/dev/null || true
# Enumerate all generated process modules dynamically
for f in build/src/m3__*.m3; do
    base=$(basename "$f" .m3)
    echo "$base" | grep -q "_procs" && continue
    echo "Module (\"$base\")"
done
echo "implementation (\"FPTest\")"
echo "program (\"sim\")"
} > build/src/m3makefile

cat > build/src/m3overrides <<OV
include("$M3UTILS/m3overrides")
OV

# Diagnostic: list generated M3 files
echo "Generated M3 files:"
ls build/src/m3__*.m3 build/src/m3__*.i3 2>/dev/null || true

# ================================================================
# Step 3: Build M3
# ================================================================
cd build/src
BUILD_OK=0
if cm3 -override > /tmp/cm3-fpadd-$$.log 2>&1; then
    BUILD_OK=1
fi
cd ../..

if [ "$BUILD_OK" -eq 0 ]; then
    echo "FAIL — M3 build failed"
    grep "error" /tmp/cm3-fpadd-$$.log | grep -v "warning\|already\|ignoring" | head -5
    exit 1
fi

# ================================================================
# Step 4: Run and extract results
# ================================================================
OUTPUT=$(perl -e 'alarm 30; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)

# Extract sink values.  The simulator prints lines like:
#   18: sink: 42
# where values are DECIMAL integers.
VALUES=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //')

# Format: collapse all sink output values
RESULT=""
for V in $VALUES; do
    if [ -n "$RESULT" ]; then RESULT="$RESULT $V"; else RESULT="$V"; fi
done

# ================================================================
# Step 5: Check result
# ================================================================
# Expected: 1077936128 = 0x40400000 = 3.0 in IEEE 754 SP
EXPECTED="1077936128"

if [ "$RESULT" = "$EXPECTED" ]; then
    echo "PASS: 1.0 + 2.0 = 3.0 (Result=$RESULT = 0x40400000)"
    exit 0
else
    echo "FAIL: expected $EXPECTED (3.0 SP), got '$RESULT'"
    echo "Full simulator output:"
    echo "$OUTPUT"
    exit 1
fi
