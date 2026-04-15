#!/bin/sh
# run-mips-hex.sh — Run a hex test through the MIPS compiled simulator
#
# Usage:
#   bash run-mips-hex.sh trivial    # expected output: 42
#   bash run-mips-hex.sh arith      # expected: arithmetic results

set -e

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
export M3UTILS=/Users/cast3dev/repo/async-toolkit/m3utils/m3utils

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
HEX_DIR="$M3UTILS/cast3/tests/interp/hex"
TEST_NAME="${1:?Usage: $0 <test-name>}"
HEX_FILE="$HEX_DIR/${TEST_NAME}.hex"

if [ ! -f "$HEX_FILE" ]; then
    echo "Error: $HEX_FILE not found" >&2
    exit 1
fi

# Read hex file into a list of Scheme integers
HEX_DATA=$(python3 -c "
import sys
words = []
for line in open('$HEX_FILE'):
    line = line.strip()
    if not line or line.startswith('//'): continue
    if '//' in line: line = line[:line.index('//')]
    line = line.strip()
    if len(line) >= 8:
        words.append(int(line[:8], 16))
print(' '.join(str(w) for w in words))
")
WORD_COUNT=$(echo "$HEX_DATA" | wc -w | tr -d ' ')
echo "=== Loading $TEST_NAME: $WORD_COUNT instructions ==="

cd "$CAST3C_DIR"
rm -rf build/src && mkdir -p build/src

# Generate a flat-design S-expression with embedded instruction data.
# The Loader sends instructions from a hardcoded array.
# The ResultSink prints results and detects halt.
echo "=== Step 1: Generating flat-design with embedded hex ==="

M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")

;; Build instruction memory initialization sequence from hex data
(define hex-words (list $HEX_DATA))
(define hex-count (length hex-words))

;; Build the Loader process S-expression.
;; The loader has an instruction array and responds to address requests.
;; For simplicity, we embed it as a flat sequence of if/else matching
;; addresses to instruction words.

;; Build array init assignments: imem[0] := word0; imem[1] := word1; ...
(define (build-imem-init words)
  (let loop ((ws words) (idx 0) (acc '()))
    (if (null? ws)
        (reverse acc)
        (loop (cdr ws) (+ idx 1)
              (cons (list 'assign
                          (list 'array-access (list 'ident \"imem\") (list 'int-lit idx))
                          (list 'int-lit (car ws)))
                    acc)))))

;; Build the flat-design with MipsSeq + Loader + ResultSink
(define mips-sexp (call-with-input-file \"tests/mips-seq.sexp\" read))

;; Extract the MipsSeq process from the cast3-file
(define (extract-module-chp sexp)
  (define chp-body #f)
  (define ports '())
  (define mod-name #f)
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'module) (set! mod-name (cadr node))
       (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))
      ((eq? (car node) 'process-type)
       (set! ports (filter (lambda (p) (and (pair? p) (eq? (car p) 'port))) (cdr node))))
      ((eq? (car node) 'chp) (set! chp-body (cadr node)))
      (else (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
  (walk sexp)
  (list mod-name ports chp-body))

(define mips-info (extract-module-chp mips-sexp))
(define mips-name (car mips-info))
(define mips-ports (cadr mips-info))
(define mips-chp (caddr mips-info))

;; Build flat-design
(define imem-init (build-imem-init hex-words))

(define loader-chp
  (cons 'seq
        (append
         ;; Declare and init imem array
         (list (list 'var-decl \"imem\"
                     (list 'array-type (list 'int-lit 0) (list 'int-lit 4095)
                           (list 'bits-type (list 'int-lit 32)))))
         imem-init
         ;; Loop: receive address, send instruction
         (list (list 'loop
                     (list 'seq
                           (list 'var-decl \"addr\" (list 'bits-type (list 'int-lit 32)))
                           (list 'recv (list 'ident \"A\") (list 'ident \"addr\"))
                           (list 'send (list 'ident \"D\")
                                 (list 'array-access (list 'ident \"imem\")
                                       (list 'rshift (list 'ident \"addr\")
                                             (list 'int-lit 2))))))))))

(define sink-chp
  (list 'loop
        (list 'seq
              (list 'var-decl \"v\" (list 'bits-type (list 'int-lit 32)))
              (list 'recv (list 'ident \"R\") (list 'ident \"v\"))
              (list 'sel
                    (list 'guard (list 'eq (list 'ident \"v\") (list 'int-lit 3735928559))
                          (list 'skip))
                    (list 'else-guard
                          (list 'print (list 'ident \"v\")))))))

;; Extract type-defs and func-defs from the mips sexp
(define (extract-defs sexp tag)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) tag) (list sexp))
    (else (apply append (map (lambda (s) (extract-defs s tag)) (cdr sexp))))))

(define type-defs (extract-defs mips-sexp 'type-def))
(define func-defs (extract-defs mips-sexp 'func-def))
(define const-defs (extract-defs mips-sexp 'const-def))

(define flat-design
  (append
   (list 'flat-design)
   type-defs
   func-defs
   const-defs
   (list
    (list 'process \"Loader\" \"T\"
          (list 'ports
                (list 'port \"A\" '- (list 'bits-type (list 'int-lit 32)))
                (list 'port \"D\" '+ (list 'bits-type (list 'int-lit 32))))
          (list 'chp loader-chp))
    (list 'process mips-name \"T\"
          (cons 'ports mips-ports)
          (list 'chp mips-chp))
    (list 'process \"ResultSink\" \"T\"
          (list 'ports
                (list 'port \"R\" '- (list 'bits-type (list 'int-lit 32))))
          (list 'chp sink-chp))
    (list 'process \"MipsTest\" \"T\"
          (list 'ports)
          (list 'subcells
                (list 'chan-decl \"la\" (list 'channel-type (list 'bits-type (list 'int-lit 32))))
                (list 'chan-decl \"ld\" (list 'channel-type (list 'bits-type (list 'int-lit 32))))
                (list 'chan-decl \"res\" (list 'channel-type (list 'bits-type (list 'int-lit 32))))
                (list 'instance \"loader\" (list 'named-type \"Loader\")
                      (list 'actuals) (list 'bindings (list 'ident \"la\") (list 'ident \"ld\")))
                (list 'instance \"cpu\" (list 'named-type mips-name)
                      (list 'actuals)
                      (list 'bindings (list 'ident \"la\") (list 'ident \"ld\") (list 'ident \"res\")))
                (list 'instance \"sink\" (list 'named-type \"ResultSink\")
                      (list 'actuals) (list 'bindings (list 'ident \"res\"))))))))

;; Write flat-design to file
(let ((port (open-output-file \"build/src/mips-test.sexp\")))
  (write flat-design port)
  (newline port)
  (close-output-port port))

(display \"Flat-design written.\") (newline)

;; Compile!
(cast3c-compile-design-file! \"build/src/mips-test.sexp\")
(exit 0)
" 2>&1 | grep "cast3c:\|topology:\|ERROR\|wrote\|registered\|Flat-design"

echo ""
echo "=== Step 2: Generate M3 build infrastructure ==="

# Extract widths
WIDTHS=$(python3 -c "
import re, glob
nums = set()
for f in glob.glob('build/src/*.imports'):
    with open(f) as fh:
        for m in re.findall(r'\. (\d+)', fh.read()):
            nums.add(int(m))
for n in sorted(nums): print(n)
")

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
    [ "$W" = "1" ] && echo "Channel (\"UInt1\",\"UInt1\")" && echo "Node (\"UInt1\",\"UInt1\")"
    [ "$W" = "32" ] && echo "Channel (\"UInt32\",\"UInt32\")"
    echo "NarrowIntOps (\"UInt${W}Ops\",\"UInt${W}\")"
done
# List all process modules
for f in build/src/m3__*.m3; do
    base=$(basename "$f" .m3)
    [ "$base" = "m3__MipsSeq_procs" ] && continue
    echo "Module (\"$base\")"
done
echo "implementation (\"MipsTest\")"
echo "program (\"sim\")"
} > build/src/m3makefile

# UInt modules
for W in $WIDTHS; do
    MAX_HEX=$(python3 -c "print('16_' + format((1<<${W})-1, 'X'))")
    cat > "build/src/UInt${W}.i3" <<IEOF
INTERFACE UInt${W};
IMPORT Mpz; IMPORT NativeInt, DynamicInt; <*NOWARN*>IMPORT Word;
CONST Width = ${W}; CONST Signed = FALSE;
VAR(*CONST*) Min, Max : Mpz.T; TYPE T = [ 16_0 .. ${MAX_HEX} ];
CONST Wide = FALSE; CONST Mask = Word.Minus(Word.Shift(1, Width), 1);
CONST NotMask = Word.Not(Mask); CONST Brand = "UInt${W}";
PROCEDURE ForceRange(VAR tgt : T; src : T);
END UInt${W}.
IEOF
    cat > "build/src/UInt${W}.m3" <<MEOF
MODULE UInt${W}; IMPORT Mpz; IMPORT Word; IMPORT CspDebug, Debug; IMPORT NativeInt, DynamicInt;
PROCEDURE ForceRange(VAR tgt : T; src : T) = BEGIN tgt := Word.And(src, Mask) END ForceRange;
VAR One : T;
BEGIN Min := Mpz.New(); Max := Mpz.New();
  Mpz.init_set_si(Min, 16_0); Mpz.init_set_si(Max, ${MAX_HEX}); One := 1;
END UInt${W}.
MEOF
done

cat > build/src/m3overrides <<'OVEOF'
include("../../../../m3overrides")
OVEOF

echo ""
echo "=== Step 3: Build M3 ==="
cd build/src && cm3 -override 2>&1 | tail -10

echo ""
echo "=== Step 4: Run $TEST_NAME ==="
cd ..
if [ -x ARM64_DARWIN/sim ]; then
    perl -e 'alarm 30; exec @ARGV' ARM64_DARWIN/sim 2>&1
else
    echo "Binary not found"
    exit 1
fi
