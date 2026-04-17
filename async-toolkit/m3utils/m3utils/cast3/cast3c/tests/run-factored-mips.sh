#!/bin/sh
# run-factored-mips.sh — Compile factored MIPS (4 files) through
# cast3c-compile-multifile!, build M3 with topology, run hex tests.
#
# Approach: compile multifile → extract sexp → build flat-design
# with Loader + MipsSeq + ResultSink → compile topology → cm3 → run.
#
# Usage:
#   bash run-factored-mips.sh           # all 7 tests
#   bash run-factored-mips.sh trivial   # one test
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
HEX_DIR="$M3UTILS/cast3/tests/interp/hex"

if [ "${1:-}" != "" ]; then
    TESTS="$1"
else
    TESTS="trivial arith branch loop jal memory count10"
fi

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

    EXPECTED=$(head -2 "$HEX_FILE" | grep "Expected" | sed 's/.*Expected output: //' || true)

    cd "$CAST3C_DIR"
    rm -rf build
    mkdir -p build/src

    # Read hex data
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

    # Step 1: Compile multifile, then build flat-design topology with Loader/Sink
    M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")

;; Step 1a: Compile factored MIPS (multifile)
;; This produces m3__MipsSeq.m3 in build/src/
;; Intercept to capture the merged sexp
(define merged-sexp #f)
(let ((orig cast3c-compile-sexp!))
  (set! cast3c-compile-sexp!
    (lambda (sexp) (set! merged-sexp sexp) (orig sexp))))
(cast3c-compile-multifile! \"$M3UTILS/cast3/designs/minimips/MipsSeq.cast3\")

;; Step 1b: Extract info from merged sexp
(define chp-body #f) (define mips-ports (quote ())) (define mod-name #f)
(define (walk node)
  (cond ((not (pair? node)) #f)
        ((eq? (car node) (quote module)) (set! mod-name (cadr node))
         (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))
        ((eq? (car node) (quote process-type))
         (set! mips-ports (filter (lambda (p) (and (pair? p) (eq? (car p) (quote port)))) (cdr node))))
        ((eq? (car node) (quote chp)) (set! chp-body (cadr node)))
        (else (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
(walk merged-sexp)

;; Step 1c: Extract type/func/const defs for the topology
(define (extract-defs sexp tag)
  (cond ((not (pair? sexp)) (quote ()))
        ((eq? (car sexp) tag) (list sexp))
        (else (apply append (map (lambda (s) (extract-defs s tag)) (cdr sexp))))))
(define type-defs (extract-defs merged-sexp (quote type-def)))
(define func-defs (extract-defs merged-sexp (quote func-def)))
(define const-defs (extract-defs merged-sexp (quote const-def)))

;; Step 1d: Build flat-design with Loader + MipsSeq + ResultSink + MipsTest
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

;; Step 1e: Write flat-design and compile topology.
;; Pre-seed compiled-types so the topology driver SKIPS recompiling
;; MipsSeq (already compiled by multifile above).  Only Loader and
;; ResultSink need topology compilation.
(let ((p (open-output-file \"build/src/mips-test.sexp\"))) (write flat-design p) (newline p) (close-output-port p))
;; Load the design, register constants/types/funcs, then compile
;; only the NON-MipsSeq processes.
(let ((design (call-with-input-file \"build/src/mips-test.sexp\" read)))
  ;; Topology step 0: register constants, funcs, types from design
  (set! *cast3c-func-table* (quote ()))
  (set! *cast3c-constants* (quote ()))
  (set! *cast3c-iface-constants* (quote ()))
  (cast3c-register-constants! design)
  (let ((design (if (null? *cast3c-constants*) design (cast3c-substitute-constants design))))
    (cast3c-register-funcs! design)
    (cast3c-reset-records!)
    (cast3c-process-type-defs! design)
    ;; Extract topology
    (let* ((topology (cast3c-extract-topology design)))
      ;; Compile only Loader and ResultSink (skip MipsSeq)
      (for-each
       (lambda (inst)
         (let ((proc-type (tinst-proc-type inst)))
           (if (not (equal? proc-type mod-name))
               (let ((proc-def (cast3c-find-process-by-name design proc-type)))
                 (if proc-def
                     (begin
                       (display (string-append \"cast3c-topology: compiling \" proc-type)) (newline)
                       (cast3c-compile-sexp! (cast3c-build-single-process-sexp proc-def))))))))
       (topo-instances topology))
      ;; Generate top-level module (MipsTest)
      (let ((proc-modules
             (map (lambda (inst)
                    (cons (tinst-proc-type inst) (string-append \"m3__\" (tinst-proc-type inst))))
                  (topo-instances topology))))
        (cast3c-write-toplevel! topology proc-modules)))))
(exit 0)
" > /dev/null 2>&1

    # Step 2: Generate int modules
    M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(define needed-types (quote ()))
(define (read-imports-file fn)
  (call-with-input-file fn
    (lambda (p)
      (let loop ()
        (let ((data (read p)))
          (if (not (eof-object? data))
              (begin
                (for-each (lambda (entry)
                  (if (pair? entry)
                      (set! needed-types (cons entry needed-types))))
                  data)
                (loop))))))))
(for-each read-imports-file
  (list \"build/src/m3__Loader.imports\"
        \"build/src/m3__MipsSeq.imports\"
        \"build/src/m3__ResultSink.imports\"))
(define mkwr (FileWr.Open \"build/src/int-types.mk\"))
(define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
(Wr.Close mkwr)
(display \"Generated int types from imports.\") (newline)
(exit 0)
" 2>&1 | grep "Generated\|ERROR" || echo "  gen failed"

    # Step 3: Build m3makefile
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

    cat > build/src/CspDebug.i3 <<'CSPDEOF'
INTERFACE CspDebug;
CONST DebugSelect   = FALSE;
CONST DebugRecv     = FALSE;
CONST DebugSend     = FALSE;
CONST DebugProbe    = FALSE;
CONST DebugSchedule = FALSE;
CONST DebugLock     = FALSE;
END CspDebug.
CSPDEOF

    cat > build/src/m3overrides <<'OV'
include("../../../../m3overrides")
OV

    # Step 4: Build
    cd build/src
    BUILD_OK=0
    if cm3 -override > /tmp/cm3-$TEST.log 2>&1; then
        BUILD_OK=1
    fi
    cd ../..

    if [ "$BUILD_OK" -eq 0 ]; then
        echo "FAIL $TEST — M3 build failed"
        grep -v "warning" /tmp/cm3-$TEST.log | grep "line\|error" | head -3
        fail=$((fail + 1))
        continue
    fi

    # Step 5: Run
    OUTPUT=$(perl -e 'alarm 30; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)
    VALUES=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //')
    RESULT=""
    for V in $VALUES; do
        DEC=$(python3 -c "
v = '$V'
v = v[2:] if v.startswith('0x') else v
n = int(v, 16)
print('HALT' if n == 0xdeadbeef else n)
")
        if [ -n "$RESULT" ]; then RESULT="$RESULT $DEC"; else RESULT="$DEC"; fi
    done

    # Normalize expected format: [exit] → HALT, with space separation
    NORM_EXPECTED=$(echo "$EXPECTED" | sed 's/\[exit\]/ HALT/g' | sed 's/^  *//' | sed 's/  */ /g')
    if [ -n "$NORM_EXPECTED" ]; then
        if [ "$RESULT" = "$NORM_EXPECTED" ]; then
            echo "PASS $TEST: $RESULT"
            pass=$((pass + 1))
        else
            echo "FAIL $TEST: got '$RESULT', expected '$NORM_EXPECTED'"
            fail=$((fail + 1))
        fi
    else
        echo "$TEST: $RESULT (no expected value)"
        pass=$((pass + 1))
    fi
done

echo ""
echo "=== Results: $pass passed, $fail failed, $skip skipped ==="
[ $fail -eq 0 ] || exit 1
