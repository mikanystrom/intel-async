#!/bin/sh
# run-acceptance.sh — Run MIPS I instruction acceptance tests.
# Each .hex file is compiled and run via MipsSeq (sequential spec).
# Output is compared to the Expected value in the hex file header.
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
M3UTILS="${M3UTILS:-$(cd "$SCRIPT_DIR/../../.." && pwd)}"

CAST3C_DIR="$M3UTILS/cast3/cast3c"

# Find cast3c binary
CAST3C=""
MAIN_REPO="${MAIN_REPO:-/Users/cast3dev/repo/async-toolkit/m3utils/m3utils}"
for p in \
    "$CAST3C_DIR/ARM64_DARWIN/cast3c" \
    "$MAIN_REPO/cast3/cast3c/ARM64_DARWIN/cast3c" \
    "$(command -v cast3c 2>/dev/null)"; do
    if [ -x "$p" 2>/dev/null ]; then CAST3C="$p"; break; fi
done
if [ -z "$CAST3C" ]; then
    echo "ERROR: cast3c binary not found" >&2
    exit 1
fi

# Ensure .top file
if [ ! -f "$M3UTILS/.top" ]; then
    if [ -f "$MAIN_REPO/.top" ]; then
        cp "$MAIN_REPO/.top" "$M3UTILS/.top"
    else
        echo "TOP=\"$M3UTILS\"" > "$M3UTILS/.top"
    fi
fi

pass=0
fail=0
skip=0

for HEX_FILE in "$SCRIPT_DIR"/*.hex; do
    [ -f "$HEX_FILE" ] || continue
    TEST=$(basename "$HEX_FILE" .hex)
    EXPECTED=$(head -2 "$HEX_FILE" | grep "Expected" | sed 's/.*Expected output: //' || true)

    if [ -z "$EXPECTED" ]; then
        echo "  SKIP $TEST — no expected output"
        skip=$((skip + 1))
        continue
    fi

    # Clean build directory
    cd "$CAST3C_DIR"
    rm -rf build/src build/ARM64_DARWIN
    mkdir -p build/src

    # Read hex data
    HEX_DATA=$(python3 -c "
import re
words = []
for line in open('$HEX_FILE'):
    line = re.sub(r'//.*', '', line).strip()
    if len(line) >= 8:
        words.append(str(int(line[:8], 16)))
print(' '.join(words))
")
    WORD_COUNT=$(echo $HEX_DATA | wc -w | tr -d ' ')

    # Compile and run via MipsSeq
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
(define needed-types (quote ()))
(define (type-key entry) (string-append (symbol->string (car entry)) \".\" (number->string (cdr entry))))
(define seen-keys (quote ()))
(define (read-imports-file fn)
  (let ((data (call-with-input-file fn read)))
    (for-each (lambda (entry)
      (if (pair? entry)
          (let ((key (type-key entry)))
            (if (not (member key seen-keys))
                (begin (set! seen-keys (cons key seen-keys))
                       (set! needed-types (cons entry needed-types)))))))
      data)))
(for-each read-imports-file
  (list \"build/src/m3__Loader.imports\" \"build/src/m3__MipsSeq.imports\" \"build/src/m3__ResultSink.imports\"))
(define mkwr (FileWr.Open \"build/src/int-types.mk\"))
(define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
(Wr.Close mkwr)
(exit 0)
" > /dev/null 2>&1
    GEN_STATUS=$?

    if [ $GEN_STATUS -ne 0 ]; then
        printf "  %-30s FAIL (gen)\n" "$TEST"
        fail=$((fail + 1))
        continue
    fi

    # Check for required files
    if [ ! -f build/src/int-types.mk ]; then
        printf "  %-30s FAIL (no int-types)\n" "$TEST"
        fail=$((fail + 1))
        continue
    fi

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
    grep -v "SchemeStubs" build/src/int-types.mk 2>/dev/null || true
    for f in build/src/m3__*.m3; do
        [ -f "$f" ] || continue
        base=$(basename "$f" .m3)
        echo "$base" | grep -q "_procs" && continue
        echo "Module (\"$base\")"
    done
    echo "implementation (\"MipsTest\")"
    echo "program (\"sim\")"
    } > build/src/m3makefile

    cat > build/src/m3overrides <<OV
include("$M3UTILS/m3overrides")
OV
    echo "TOP=\"$(cat $M3UTILS/.top | sed 's/TOP="//' | sed 's/"$//')\"" > build/src/.top

    # Build
    cd build/src
    if ! cm3 -override > /tmp/cm3-accept-$TEST.log 2>&1; then
        cd ../..
        printf "  %-30s FAIL (cm3)\n" "$TEST"
        fail=$((fail + 1))
        continue
    fi
    cd ../..

    # Run
    OUTPUT=$(perl -e 'alarm 10; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)
    VALUES=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //')

    RESULT=""
    for V in $VALUES; do
        if [ "$V" = "3735928559" ]; then DEC="HALT"
        else DEC="$V"
        fi
        if [ -n "$RESULT" ]; then RESULT="$RESULT $DEC"; else RESULT="$DEC"; fi
    done

    if [ "$RESULT" = "$EXPECTED" ]; then
        printf "  %-30s PASS\n" "$TEST"
        pass=$((pass + 1))
    else
        printf "  %-30s FAIL (got '%s', expected '%s')\n" "$TEST" "$RESULT" "$EXPECTED"
        fail=$((fail + 1))
    fi
done

echo ""
echo "================================================================"
echo "  Total: $pass pass, $fail fail, $skip skip"
echo "================================================================"

[ "$fail" -gt 0 ] && exit 1
exit 0
