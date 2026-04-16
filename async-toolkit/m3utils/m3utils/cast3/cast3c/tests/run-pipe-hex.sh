#!/bin/sh
# run-pipe-hex.sh — Run a MIPS hex test through the pipelined MIPS.
# Usage: bash run-pipe-hex.sh <test-name>   (e.g. trivial, arith)
set -u
export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3C_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
HEX_DIR="$M3UTILS/cast3/tests/interp/hex"

TEST="${1:-trivial}"
HEX_FILE="$HEX_DIR/${TEST}.hex"
[ ! -f "$HEX_FILE" ] && echo "Hex not found: $HEX_FILE" && exit 1

# Read hex words
HEX_DATA=$(python3 -c "
import re
words = []
for line in open('$HEX_FILE'):
    line = re.sub(r'//.*', '', line).strip()
    if len(line) >= 8:
        words.append(str(int(line[:8], 16)))
print(' '.join(words))
")

# Merge pipeline sexp is at /tmp/pipeline-merged.sexp — if not there, error
MERGED=/tmp/pipeline-merged.sexp
if [ ! -f "$MERGED" ]; then
    echo "Pipeline sexp not found at $MERGED"
    echo "Run the pipeline merge step first."
    exit 1
fi

cd "$CAST3C_DIR"
rm -rf build/src build/ARM64_DARWIN
mkdir -p build/src

# Compile with hex injection into Fetch's imem
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(define raw (call-with-input-file \"$MERGED\" read))

;; Convert (cast3-file ...) to (flat-design ...)
;; by extracting type-defs, const-defs, func-defs from interface MipsTypes
;; and the process definitions from modules.
(define (cast3-to-flat cf)
  (let ((items (cdr cf))
        (defs (quote ()))
        (procs (quote ())))
    (for-each (lambda (item)
      (if (pair? item)
          (case (car item)
            ((interface)
             ;; Extract type-def, const-def, func-def from interfaces
             (for-each (lambda (d)
               (if (and (pair? d) (memq (car d) (quote (type-def const-def func-def))))
                   (set! defs (cons d defs))))
               (cddr item)))
            ((module)
             ;; Extract process: (module \"N\" (exports ...) (reveal \"T\" (process ...)))
             (let find-proc ((children (cddr item)))
               (cond
                 ((null? children) #f)
                 ((and (pair? (car children)) (eq? (car (car children)) (quote reveal)))
                  (let* ((reveal (car children))
                         (proc-body (caddr reveal))
                         (mod-name (cadr item)))
                    ;; Find ports from the matching interface
                    (let find-intf ((rest (cdr cf)))
                      (cond
                        ((null? rest) #f)
                        ((and (pair? (car rest)) (eq? (car (car rest)) (quote interface))
                              (equal? (cadr (car rest)) mod-name))
                         (let* ((intf (car rest))
                                (pt (let find-pt ((ib (cddr intf)))
                                      (cond ((null? ib) #f)
                                            ((and (pair? (car ib)) (eq? (car (car ib)) (quote type-opaque)))
                                             (let ((pt-body (caddr (car ib))))
                                               (if (and (pair? pt-body) (eq? (car pt-body) (quote process-type)))
                                                   pt-body #f)))
                                            (else (find-pt (cdr ib)))))))
                           (if pt
                               (let ((ports (filter (lambda (p) (and (pair? p) (eq? (car p) (quote port)))) (cdr pt)))
                                     (chp-parts (filter (lambda (p) (and (pair? p) (memq (car p) (quote (chp subcells))))) (cdr proc-body))))
                                 (set! procs (cons (append (list (quote process) mod-name \"T\" (cons (quote ports) ports)) chp-parts) procs)))
                               #f)))
                        (else (find-intf (cdr rest)))))))
                 (else (find-proc (cdr children))))))
            (else #f))))
      items)
    (cons (quote flat-design) (append (reverse defs) (reverse procs)))))

(define design (cast3-to-flat raw))

;; Inject imem initializers into Fetch's CHP body
(define hex-words (list $HEX_DATA))
(define (build-imem-init words)
  (let loop ((ws words) (idx 0) (acc (quote ())))
    (if (null? ws) (reverse acc)
        (loop (cdr ws) (+ idx 1)
              (cons (list (quote assign)
                          (list (quote array-access) (list (quote ident) \"imem\") (list (quote int-lit) idx))
                          (list (quote int-lit) (car ws))) acc)))))
(define imem-init (build-imem-init hex-words))

;; Find Fetch process and inject before the loop
(define (inject-into-fetch items)
  (map (lambda (item)
         (if (and (pair? item) (eq? (car item) (quote process))
                  (equal? (cadr item) \"Fetch\"))
             (let* ((ports (cadddr item))
                    (chp-node (car (cdr (cdddr item))))
                    (chp-body (cadr chp-node)))
               (if (and (pair? chp-body) (eq? (car chp-body) (quote seq)))
                   (let ((stmts (cdr chp-body)))
                     (list (quote process) \"Fetch\" \"T\" ports
                           (list (quote chp)
                                 (cons (quote seq) (append imem-init stmts)))))
                   item))
             item))
       items))

(define modified (cons (car design) (inject-into-fetch (cdr design))))
(cast3c-compile-design! modified)
(exit 0)
" > /tmp/pipe-compile.log 2>&1

if ! grep -q "compilation complete" /tmp/pipe-compile.log; then
    echo "FAIL: cast3c compilation failed"
    tail -10 /tmp/pipe-compile.log
    exit 1
fi

# Generate int types
M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(define needed-types (quote ()))
(define (read-imports-file fn)
  (let ((data (call-with-input-file fn read)))
    (for-each (lambda (entry)
      (if (pair? entry) (set! needed-types (cons entry needed-types))))
      data)))
(for-each read-imports-file
  (list \"build/src/m3__Fetch.imports\" \"build/src/m3__Decode.imports\"
        \"build/src/m3__Execute.imports\" \"build/src/m3__MemStage.imports\"
        \"build/src/m3__Writeback.imports\" \"build/src/m3__RegFile.imports\"
        \"build/src/m3__DataMem.imports\"))
(define mkwr (FileWr.Open \"build/src/int-types.mk\"))
(define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
(Wr.Close mkwr)
(exit 0)" > /tmp/pipe-intf.log 2>&1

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
    grep -v "SchemeStubs" build/src/int-types.mk
    for f in build/src/m3__*.m3; do
        base=$(basename "$f" .m3)
        echo "$base" | grep -q "_procs" && continue
        echo "Module (\"$base\")"
    done
    echo "implementation (\"MiniMipsPipeline\")"
    echo "program (\"sim\")"
} > build/src/m3makefile
cat > build/src/m3overrides <<'OV'
include("../../../../m3overrides")
OV

# Build
cd build/src
if ! cm3 -override > /tmp/pipe-cm3.log 2>&1; then
    echo "FAIL: cm3 build failed"
    grep "error" /tmp/pipe-cm3.log | grep -v "warning\|ignoring" | head -5
    exit 1
fi
cd ../..

# Run
echo "Running pipelined MIPS with $TEST.hex..."
OUTPUT=$(perl -e 'alarm 30; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)

# Check for runtime error
if echo "$OUTPUT" | grep -q "runtime error"; then
    echo "FAIL: runtime error"
    echo "$OUTPUT" | head -10
    exit 1
fi

# Extract output values (pipeline uses "execute:" not "sink:")
VALUES=$(echo "$OUTPUT" | grep -E "sink:|execute:" | sed 's/.*: //' | head -15)
RESULT=""
for V in $VALUES; do
    DEC=$(python3 -c "
v = '$V'
v = v[2:] if v.startswith('0x') else v
n = int(v, 16)
print('HALT' if n == 0xdeadbeef else n)
")
    RESULT="$RESULT $DEC"
done
RESULT=$(echo "$RESULT" | sed 's/^ //')

# Expected output
EXPECTED=$(head -2 "$HEX_FILE" | grep "Expected" | sed 's/.*Expected output: //' || true)

echo "$TEST: $RESULT  (expected: $EXPECTED)"
