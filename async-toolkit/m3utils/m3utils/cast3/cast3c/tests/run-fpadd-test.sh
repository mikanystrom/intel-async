#!/bin/sh
# run-fpadd-test.sh — Compile and run single-precision FP adder
# Test: 1.0 + 2.0 = 3.0 (0x3F800000 + 0x40000000 = 0x40400000 = 1077936128)
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export M3UTILS="${M3UTILS:-$(cd "$SCRIPT_DIR/../../.." && pwd)}"

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3FE="$M3UTILS/cast3/parse/ARM64_DARWIN/cast3fe"

CAST3C=""
MAIN_REPO="${MAIN_REPO:-/Users/cast3dev/repo/async-toolkit/m3utils/m3utils}"
for p in "$CAST3C_DIR/ARM64_DARWIN/cast3c" "$MAIN_REPO/cast3/cast3c/ARM64_DARWIN/cast3c"; do
    if [ -x "$p" 2>/dev/null ]; then CAST3C="$p"; break; fi
done
if [ -z "$CAST3C" ]; then echo "ERROR: cast3c not found" >&2; exit 1; fi
if [ ! -f "$M3UTILS/.top" ]; then echo "TOP=\"$M3UTILS\"" > "$M3UTILS/.top"; fi

cd "$CAST3C_DIR"
rm -rf build
mkdir -p build/src

# Parse FPAddGeneric
"$CAST3FE" "$M3UTILS/cast3/designs/fp/FPAddGeneric.cast3" > build/src/fpadd-parsed.sexp 2>/dev/null

echo "--- Compiling FPAddSP test ---"

# Build flat-design: Stim + FPAdd(E=8,M=23) + Sink + Top
# Follows the same pattern as run-all-mips.sh
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e '
(load "src/setup.scm")
(define fpadd (call-with-input-file "build/src/fpadd-parsed.sexp" read))

;; Substitute E=8, M=23
(define (subst sexp)
  (cond ((not (pair? sexp)) sexp)
        ((and (eq? (car sexp) (quote ident)) (equal? (cadr sexp) "E")) (quote (int-lit 8)))
        ((and (eq? (car sexp) (quote ident)) (equal? (cadr sexp) "M")) (quote (int-lit 23)))
        (else (map subst sexp))))

;; Extract ports from interface process-type
(define (find-ports sexp)
  (cond ((not (pair? sexp)) (quote ()))
        ((eq? (car sexp) (quote process-type))
         (filter (lambda (x) (and (pair? x) (eq? (car x) (quote port)))) (cdr sexp)))
        (else (apply append (map find-ports (cdr sexp))))))

;; Extract chp body
(define (find-chp sexp)
  (cond ((not (pair? sexp)) #f)
        ((eq? (car sexp) (quote chp)) sexp)
        (else (let loop ((items (cdr sexp)))
                (if (null? items) #f (or (find-chp (car items)) (loop (cdr items))))))))

(define ports (subst (find-ports fpadd)))
(define chp (subst (find-chp fpadd)))

;; Stimulus: sends A=1.0, B=2.0, Mode=0(RNE) on channels
(define stim-proc
  (list (quote process) "Stim" "T"
    (list (quote ports)
      (list (quote port) "A" (quote +) (quote (bits-type (int-lit 32))))
      (list (quote port) "B" (quote +) (quote (bits-type (int-lit 32))))
      (list (quote port) "Mode" (quote +) (quote (nat-type (int-lit 0) (int-lit 3)))))
    (list (quote chp)
      (list (quote seq)
        (list (quote send) (quote (ident "A")) (quote (int-lit 1065353216)))
        (list (quote send) (quote (ident "B")) (quote (int-lit 1073741824)))
        (list (quote send) (quote (ident "Mode")) (quote (int-lit 0)))))))

;; Sink: receives Result and Flags, prints result
(define sink-proc
  (list (quote process) "Sink" "T"
    (list (quote ports)
      (list (quote port) "R" (quote -) (quote (bits-type (int-lit 32))))
      (list (quote port) "F" (quote -) (quote (bits-type (int-lit 4)))))
    (list (quote chp)
      (list (quote seq)
        (list (quote var-decl) "v" (quote (bits-type (int-lit 32))))
        (list (quote var-decl) "f" (quote (bits-type (int-lit 4))))
        (list (quote recv) (quote (ident "R")) (quote (ident "v")))
        (list (quote recv) (quote (ident "F")) (quote (ident "f")))
        (list (quote print) (quote (ident "v")))))))

;; FPAddSP process
(define fpadd-proc
  (list (quote process) "FPAddSP" "T" (cons (quote ports) ports) chp))

;; Top-level wiring
(define top-proc
  (list (quote process) "FPTest" "T" (list (quote ports))
    (list (quote subcells)
      (list (quote chan-decl) "ca"  (quote (channel-type (bits-type (int-lit 32)))))
      (list (quote chan-decl) "cb"  (quote (channel-type (bits-type (int-lit 32)))))
      (list (quote chan-decl) "cm"  (quote (channel-type (nat-type (int-lit 0) (int-lit 3)))))
      (list (quote chan-decl) "cr"  (quote (channel-type (bits-type (int-lit 32)))))
      (list (quote chan-decl) "cf"  (quote (channel-type (bits-type (int-lit 4)))))
      (list (quote instance) "stim" (quote (named-type "Stim")) (quote (actuals))
            (list (quote bindings) (quote (ident "ca")) (quote (ident "cb")) (quote (ident "cm"))))
      (list (quote instance) "adder" (quote (named-type "FPAddSP")) (quote (actuals))
            (list (quote bindings) (quote (ident "ca")) (quote (ident "cb")) (quote (ident "cm"))
                                   (quote (ident "cr")) (quote (ident "cf"))))
      (list (quote instance) "sink" (quote (named-type "Sink")) (quote (actuals))
            (list (quote bindings) (quote (ident "cr")) (quote (ident "cf")))))))

(define flat (list (quote flat-design) stim-proc fpadd-proc sink-proc top-proc))
(let ((p (open-output-file "build/src/fpadd-test.sexp"))) (write flat p) (newline p) (close-output-port p))
(cast3c-compile-design-file! "build/src/fpadd-test.sexp")

;; int-types
(define needed (quote ())) (define seen (quote ()))
(define (tkey e) (string-append (symbol->string (car e)) "." (number->string (cdr e))))
(define (rimports fn)
  (let ((ok #t)) (unwind-protect
    (let ((d (call-with-input-file fn read)))
      (for-each (lambda (e) (if (pair? e) (let ((k (tkey e)))
        (if (not (member k seen)) (begin (set! seen (cons k seen)) (set! needed (cons e needed))))))) d))
    (set! ok #f))))
(rimports "build/src/m3__FPAddSP.imports")
(rimports "build/src/m3__Stim.imports")
(rimports "build/src/m3__Sink.imports")
(define w (FileWr.Open "build/src/int-types.mk"))
(define (mw . x) (Wr.PutText w (apply string-append x)))
(for-each (lambda (i) (m3-make-intf mw i)) needed)
(Wr.Close w)
(display "int-types done.") (newline)
(exit 0)
' 2>&1
if [ $? -ne 0 ]; then echo "FAIL — cast3c compilation"; exit 1; fi

# m3makefile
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
echo 'Module ("m3__Stim")'
echo 'Module ("m3__FPAddSP")'
echo 'Module ("m3__Sink")'
echo 'implementation ("FPTest")'
echo 'program ("sim")'
} > build/src/m3makefile

cat > build/src/m3overrides <<OV
include("$M3UTILS/m3overrides")
OV

# List generated M3 files for debugging
echo "Generated M3 files:"
ls build/src/m3__*.m3 build/src/m3__*.i3 2>/dev/null

cd build/src
if cm3 -override > /tmp/cm3-fpadd.log 2>&1; then
    cd ../..
    OUTPUT=$(perl -e 'alarm 10; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)
    VALUE=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //')
    echo "Result: $VALUE (expected: 1077936128 = 0x40400000 = 3.0)"
else
    cd ../..
    echo "FAIL — M3 build"
    grep "error" /tmp/cm3-fpadd.log | grep -v warning | head -5
fi
