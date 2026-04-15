#!/bin/sh
# debug-mips.sh — Debug MIPS instruction delivery
# Uses a simple hardcoded Loader (no arrays) to isolate the issue
set -e

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
cd "$CAST3C_DIR"
rm -rf build/src build/ARM64_DARWIN
mkdir -p build/src

echo "=== Step 1: Generate and compile debug test ==="
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e '
(load "src/setup.scm")
(define mips-sexp (call-with-input-file "tests/mips-seq.sexp" read))

;; Extract mips process info
(define chp-body #f) (define mips-ports (quote ())) (define mod-name #f)
(define (walk node)
  (cond ((not (pair? node)) #f)
        ((eq? (car node) (quote module))
         (set! mod-name (cadr node))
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

;; Hardcoded loader: trivial.hex = 5 instructions
;; 0x24020001 = 604110849, 0x2404002A = 604241962, 0x0000000C = 12, 0x2402000A = 604110858
(define loader-chp
  (list (quote loop)
    (list (quote seq)
      (list (quote var-decl) "addr" (list (quote bits-type) (list (quote int-lit) 32)))
      (list (quote var-decl) "data" (list (quote bits-type) (list (quote int-lit) 32)))
      (list (quote recv) (list (quote ident) "A") (list (quote ident) "addr"))
      (list (quote assign) (list (quote ident) "data") (list (quote int-lit) 0))
      (list (quote det-sel)
        (list (quote guard) (list (quote eq) (list (quote ident) "addr") (list (quote int-lit) 0))
              (list (quote assign) (list (quote ident) "data") (list (quote int-lit) 604110849)))
        (list (quote guard) (list (quote eq) (list (quote ident) "addr") (list (quote int-lit) 4))
              (list (quote assign) (list (quote ident) "data") (list (quote int-lit) 604241962)))
        (list (quote guard) (list (quote eq) (list (quote ident) "addr") (list (quote int-lit) 8))
              (list (quote assign) (list (quote ident) "data") (list (quote int-lit) 12)))
        (list (quote guard) (list (quote eq) (list (quote ident) "addr") (list (quote int-lit) 12))
              (list (quote assign) (list (quote ident) "data") (list (quote int-lit) 604110858)))
        (list (quote guard) (list (quote eq) (list (quote ident) "addr") (list (quote int-lit) 16))
              (list (quote assign) (list (quote ident) "data") (list (quote int-lit) 12)))
        (list (quote else-guard) (list (quote skip))))
      (list (quote print) (list (quote ident) "data"))
      (list (quote send) (list (quote ident) "D") (list (quote ident) "data")))))

(define sink-chp
  (list (quote loop)
    (list (quote seq)
      (list (quote var-decl) "v" (list (quote bits-type) (list (quote int-lit) 32)))
      (list (quote recv) (list (quote ident) "R") (list (quote ident) "v"))
      (list (quote print) (list (quote ident) "v")))))

(define flat-design
  (append (list (quote flat-design)) type-defs func-defs const-defs
   (list
    (list (quote process) "Loader" "T"
          (list (quote ports)
                (list (quote port) "A" (quote -) (list (quote bits-type) (list (quote int-lit) 32)))
                (list (quote port) "D" (quote +) (list (quote bits-type) (list (quote int-lit) 32))))
          (list (quote chp) loader-chp))
    (list (quote process) mod-name "T"
          (cons (quote ports) mips-ports)
          (list (quote chp) chp-body))
    (list (quote process) "Sink" "T"
          (list (quote ports)
                (list (quote port) "R" (quote -) (list (quote bits-type) (list (quote int-lit) 32))))
          (list (quote chp) sink-chp))
    (list (quote process) "MipsTest" "T"
          (list (quote ports))
          (list (quote subcells)
                (list (quote chan-decl) "la" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
                (list (quote chan-decl) "ld" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
                (list (quote chan-decl) "res" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
                (list (quote instance) "loader" (list (quote named-type) "Loader")
                      (list (quote actuals)) (list (quote bindings) (list (quote ident) "la") (list (quote ident) "ld")))
                (list (quote instance) "cpu" (list (quote named-type) mod-name)
                      (list (quote actuals)) (list (quote bindings) (list (quote ident) "la") (list (quote ident) "ld") (list (quote ident) "res")))
                (list (quote instance) "sink" (list (quote named-type) "Sink")
                      (list (quote actuals)) (list (quote bindings) (list (quote ident) "res"))))))))

(let ((p (open-output-file "build/src/mips-debug.sexp")))
  (write flat-design p) (newline p) (close-output-port p))
(display "Flat-design written.") (newline)
(cast3c-compile-design-file! "build/src/mips-debug.sexp")
(exit 0)
' 2>&1 | grep "cast3c:\|topology:\|ERROR\|wrote\|Flat"

echo ""
echo "=== Step 2: Generate M3 infrastructure ==="

# Extract widths from ALL import files
WIDTHS=$(python3 << 'PYEOF'
import re, glob
nums = set()
for f in glob.glob('build/src/*.imports'):
    with open(f) as fh:
        for m in re.findall(r'\. (\d+)', fh.read()):
            nums.add(int(m))
for n in sorted(nums):
    print(n)
PYEOF
)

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
for W in $WIDTHS; do
    echo "Module (\"UInt${W}\")"
    if [ "$W" = "1" ]; then
        echo "Channel (\"UInt1\",\"UInt1\")"
        echo "Node (\"UInt1\",\"UInt1\")"
    fi
    if [ "$W" = "32" ]; then
        echo "Channel (\"UInt32\",\"UInt32\")"
    fi
    if [ "$W" -le 63 ]; then
        echo "NarrowIntOps (\"UInt${W}Ops\",\"UInt${W}\")"
    else
        echo "WideIntOps (\"UInt${W}Ops\",\"UInt${W}\")"
    fi
done
for f in build/src/m3__*.m3; do
    base=$(basename "$f" .m3)
    echo "$base" | grep -q "_procs" && continue
    echo "Module (\"$base\")"
done
echo "implementation (\"MipsTest\")"
echo "program (\"sim\")"
} > build/src/m3makefile

# UInt modules
for W in $WIDTHS; do
    if [ "$W" -le 63 ]; then
        MAX_HEX=$(python3 -c "print('16_' + format((1<<${W})-1, 'X'))")
        WIDE="FALSE"
        TYPE_DECL="TYPE T = [ 16_0 .. ${MAX_HEX} ];"
    else
        MAX_HEX="16_FFFFFFFFFFFFFFFF"
        WIDE="TRUE"
        TYPE_DECL="TYPE T = Word.T;"
    fi
    cat > "build/src/UInt${W}.i3" <<IEOF
INTERFACE UInt${W};
IMPORT Mpz; IMPORT NativeInt, DynamicInt; <*NOWARN*>IMPORT Word;
CONST Width = ${W}; CONST Signed = FALSE;
VAR(*CONST*) Min, Max : Mpz.T; ${TYPE_DECL}
CONST Wide = ${WIDE}; CONST Mask = Word.Minus(Word.Shift(1, MIN(Width, 63)), 1);
CONST NotMask = Word.Not(Mask); CONST Brand = "UInt${W}";
PROCEDURE ForceRange(VAR tgt : T; src : T);
END UInt${W}.
IEOF
    if [ "$W" -le 63 ]; then
        MAX_INIT="Mpz.init_set_si(Max, ${MAX_HEX})"
    else
        MAX_INIT="Mpz.init_set_si(Max, 16_7FFFFFFFFFFFFFFF)"
    fi
    cat > "build/src/UInt${W}.m3" <<MEOF
MODULE UInt${W}; IMPORT Mpz; IMPORT Word; IMPORT CspDebug, Debug; IMPORT NativeInt, DynamicInt;
PROCEDURE ForceRange(VAR tgt : T; src : T) = BEGIN tgt := Word.And(src, Mask) END ForceRange;
VAR One : T;
BEGIN Min := Mpz.New(); Max := Mpz.New();
  Mpz.init_set_si(Min, 16_0); ${MAX_INIT}; One := 1;
END UInt${W}.
MEOF
done

cat > build/src/m3overrides <<'OVEOF'
include("../../../../m3overrides")
OVEOF

echo ""
echo "=== Step 3: Build M3 ==="
cd build/src && cm3 -override 2>&1 | grep -E "^\".*error|linking|Fatal" | head -10

echo ""
echo "=== Step 4: Run ==="
cd ..
if [ -x ARM64_DARWIN/sim ]; then
    perl -e 'alarm 10; exec @ARGV' ARM64_DARWIN/sim 2>&1 | head -20
else
    echo "Binary not found"
fi
