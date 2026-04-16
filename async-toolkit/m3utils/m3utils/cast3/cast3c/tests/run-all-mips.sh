#!/bin/sh
# run-all-mips.sh — Run all MIPS hex tests through cast3c
# Usage: bash run-all-mips.sh [test-name]
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
HEX_DIR="$M3UTILS/cast3/tests/interp/hex"
HALT="0xdeadbeef"

if [ "${1:-}" != "" ]; then
    TESTS="$1"
else
    TESTS="trivial arith branch loop jal memory count10"
fi

# Step 1: Build once (with trivial.hex — the loader will be different per test)
# Actually, need to rebuild per test since the loader is embedded in the flat-design

pass=0
fail=0
skip=0

for TEST in $TESTS; do
    HEX_FILE="$HEX_DIR/${TEST}.hex"
    if [ ! -f "$HEX_FILE" ]; then
        echo "SKIP $TEST — hex file not found"
        skip=$((skip + 1))
        continue
    fi

    # Expected output (from hex file comment)
    EXPECTED=$(head -2 "$HEX_FILE" | grep "Expected" | sed 's/.*Expected output: //' || true)

    # Build flat-design and compile
    cd "$CAST3C_DIR"
    rm -rf build/src build/ARM64_DARWIN
    mkdir -p build/src

    # Read hex data: strip comments, take first 8 hex chars per line, convert
    # to decimal integer.  Use python3 for portability (BSD awk on macOS
    # lacks strtonum).
    HEX_DATA=$(python3 -c "
import sys, re
words = []
for line in open('$HEX_FILE'):
    line = re.sub(r'//.*', '', line).strip()
    if len(line) >= 8:
        words.append(str(int(line[:8], 16)))
print(' '.join(words))
")
    WORD_COUNT=$(echo $HEX_DATA | wc -w | tr -d ' ')

    # Build flat-design via cast3c
    M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(define mips-sexp (call-with-input-file \"tests/mips-seq.sexp\" read))
(define chp-body #f) (define mips-ports (quote ())) (define mod-name #f)
(define (walk node)
  (cond ((not (pair? node)) #f)
        ((eq? (car node) (quote module)) (set! mod-name (cadr node))
         (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))
        ((eq? (car node) (quote process-type))
         (set! mips-ports (filter (lambda (p) (and (pair? p) (eq? (car p) (quote port)))) (cdr node))))
        ((eq? (car node) (quote chp)) (set! chp-body (cadr node)))
        (else (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
(walk mips-sexp)
(define (extract-defs sexp tag)
  (cond ((not (pair? sexp)) (quote ()))
        ((eq? (car sexp) tag) (list sexp))
        (else (apply append (map (lambda (s) (extract-defs s tag)) (cdr sexp))))))
(define type-defs (extract-defs mips-sexp (quote type-def)))
(define func-defs (extract-defs mips-sexp (quote func-def)))
(define const-defs (extract-defs mips-sexp (quote const-def)))
(define hex-words (list $HEX_DATA))
(define (build-imem-init words)
  (let loop ((ws words) (idx 0) (acc (quote ())))
    (if (null? ws) (reverse acc)
        (loop (cdr ws) (+ idx 1)
              (cons (list (quote assign) (list (quote array-access) (list (quote ident) \"imem\") (list (quote int-lit) idx))
                    (list (quote int-lit) (car ws))) acc)))))
(define imem-init (build-imem-init hex-words))
(define loader-chp
  (cons (quote seq) (append
    (list (list (quote var-decl) \"imem\" (list (quote array-type) (list (quote int-lit) 0) (list (quote int-lit) 4095) (list (quote bits-type) (list (quote int-lit) 32)))))
    imem-init
    (list (list (quote loop) (list (quote seq)
      (list (quote var-decl) \"addr\" (list (quote bits-type) (list (quote int-lit) 32)))
      (list (quote recv) (list (quote ident) \"A\") (list (quote ident) \"addr\"))
      (list (quote send) (list (quote ident) \"D\") (list (quote array-access) (list (quote ident) \"imem\") (list (quote rshift) (list (quote ident) \"addr\") (list (quote int-lit) 2))))))))))
(define sink-chp
  (list (quote loop) (list (quote seq)
    (list (quote var-decl) \"v\" (list (quote bits-type) (list (quote int-lit) 32)))
    (list (quote recv) (list (quote ident) \"R\") (list (quote ident) \"v\"))
    (list (quote print) (list (quote ident) \"v\")))))
(define flat-design
  (append (list (quote flat-design)) type-defs func-defs const-defs
   (list
    (list (quote process) \"Loader\" \"T\"
          (list (quote ports) (list (quote port) \"A\" (quote -) (list (quote bits-type) (list (quote int-lit) 32)))
                              (list (quote port) \"D\" (quote +) (list (quote bits-type) (list (quote int-lit) 32))))
          (list (quote chp) loader-chp))
    (list (quote process) mod-name \"T\" (cons (quote ports) mips-ports) (list (quote chp) chp-body))
    (list (quote process) \"ResultSink\" \"T\"
          (list (quote ports) (list (quote port) \"R\" (quote -) (list (quote bits-type) (list (quote int-lit) 32))))
          (list (quote chp) sink-chp))
    (list (quote process) \"MipsTest\" \"T\" (list (quote ports))
          (list (quote subcells)
                (list (quote chan-decl) \"la\" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
                (list (quote chan-decl) \"ld\" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
                (list (quote chan-decl) \"res\" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
                (list (quote instance) \"loader\" (list (quote named-type) \"Loader\") (list (quote actuals)) (list (quote bindings) (list (quote ident) \"la\") (list (quote ident) \"ld\")))
                (list (quote instance) \"cpu\" (list (quote named-type) mod-name) (list (quote actuals)) (list (quote bindings) (list (quote ident) \"la\") (list (quote ident) \"ld\") (list (quote ident) \"res\")))
                (list (quote instance) \"sink\" (list (quote named-type) \"ResultSink\") (list (quote actuals)) (list (quote bindings) (list (quote ident) \"res\"))))))))
(let ((p (open-output-file \"build/src/mips-test.sexp\"))) (write flat-design p) (newline p) (close-output-port p))
(cast3c-compile-design-file! \"build/src/mips-test.sexp\")
(exit 0)
" > /dev/null 2>&1

    # Generate int modules: read imports, call cspc's m3-make-intf
    M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
;; Read all .imports files to find needed types
(define needed-types (quote ()))
(define (read-imports-file fn)
  (let ((data (call-with-input-file fn read)))
    (for-each (lambda (entry)
      (if (pair? entry)
          (set! needed-types (cons entry needed-types))))
      data)))
(for-each read-imports-file
  (list \"build/src/m3__Loader.imports\"
        \"build/src/m3__MipsSeq.imports\"
        \"build/src/m3__ResultSink.imports\"))
;; Use cspc's m3-make-intf to generate all type modules
(define mkwr (FileWr.Open \"build/src/int-types.mk\"))
(define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
(Wr.Close mkwr)
(display \"Generated int types from imports.\") (newline)
(exit 0)
" 2>&1 | grep "Generated\|m3-make-intf\|ERROR" || echo "  gen failed"

    # Build m3makefile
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
    grep -v "SchemeStubs" build/src/int-types.mk
    for f in build/src/m3__*.m3; do
        base=$(basename "$f" .m3)
        echo "$base" | grep -q "_procs" && continue
        echo "Module (\"$base\")"
    done
    echo "implementation (\"MipsTest\")"
    echo "program (\"sim\")"
    } > build/src/m3makefile

    cat > build/src/m3overrides <<'OV'
include("../../../../m3overrides")
OV

    # Build
    cd build/src
    BUILD_OK=0
    if cm3 -override > /tmp/cm3-$TEST.log 2>&1; then
        BUILD_OK=1
    fi
    cd ../..

    if [ "$BUILD_OK" -eq 0 ]; then
        echo "FAIL $TEST — M3 build failed"
        grep "error" /tmp/cm3-$TEST.log | grep -v "warning\|already\|ignoring" | head -3
        fail=$((fail + 1))
        continue
    fi

    # Run
    OUTPUT=$(perl -e 'alarm 30; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)
    # Extract sink values (hex)
    VALUES=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //')
    # Convert to decimal, filter halt sentinel
    RESULT=""
    for V in $VALUES; do
        # V is a hex string (e.g. "0x1234..." or "deadbeef").  Convert via
        # python3 (BSD awk lacks strtonum).  Sentinel 0xdeadbeef -> "HALT".
        DEC=$(python3 -c "
v = '$V'
v = v[2:] if v.startswith('0x') else v
n = int(v, 16)
print('HALT' if n == 0xdeadbeef else n)
")
        if [ -n "$RESULT" ]; then RESULT="$RESULT $DEC"; else RESULT="$DEC"; fi
    done

    echo -n "$TEST: $RESULT"
    if [ -n "$EXPECTED" ]; then
        echo "  (expected: $EXPECTED)"
    else
        echo ""
    fi
    pass=$((pass + 1))
done

echo ""
echo "=== Results: $pass ran, $fail failed, $skip skipped ==="
