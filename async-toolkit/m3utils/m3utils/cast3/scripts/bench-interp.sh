#!/bin/sh
# bench-interp.sh — Benchmark the CHP-3 interpreter on MipsSeq
#
# Usage:
#   /usr/bin/time -p bash cast3/scripts/bench-interp.sh trivial [max-steps]
#   /usr/bin/time -p bash cast3/scripts/bench-interp.sh bench5 [max-steps]
#   /usr/bin/time -p bash cast3/scripts/bench-interp.sh bench10k 500000
#
# Uses run-minimips-test.sh's approach (inject-hex-load) but adds RESET input.
# Outputs only the MIPS program output and timing.

set -e

CAST3_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ELAB_DIR="$CAST3_ROOT/elaborate/src"
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
CAST3FE="$CAST3_ROOT/parse/ARM64_DARWIN/cast3fe"
MIPS_DIR="$CAST3_ROOT/designs/minimips"
MIPS_SRC="$MIPS_DIR/MipsSeq.cast3"

HEX_NAME="$1"
MAX_STEPS="${2:-10000000}"

if [ -z "$HEX_NAME" ]; then
    echo "Usage: $0 <test-name> [max-steps]" >&2
    exit 1
fi

HEX_FILE=""
for candidate in \
    "$CAST3_ROOT/tests/interp/hex/${HEX_NAME}.hex" \
    "$CAST3_ROOT/tests/interp/hex/$HEX_NAME" \
    "$HEX_NAME"; do
    if [ -f "$candidate" ]; then
        HEX_FILE="$(cd "$(dirname "$candidate")" && pwd)/$(basename "$candidate")"
        break
    fi
done

if [ ! -f "$HEX_FILE" ]; then
    echo "Error: hex file not found: $HEX_NAME" >&2
    exit 1
fi

# Copy hex file to MipsSeq dir as program.hex for readHexInts
cp "$HEX_FILE" "$MIPS_DIR/program.hex"

# Step 1: Parse
PARSED="/tmp/bench_parsed_$$.sexp"
"$CAST3FE" "$MIPS_SRC" > "$PARSED"

# Step 2: Elaborate
ELAB="/tmp/bench_elab_$$.sexp"
"$MSCHEME" -e "
(load \"${ELAB_DIR}/cast3-accessors.scm\") 
(load \"${ELAB_DIR}/types.scm\")
(load \"${ELAB_DIR}/env.scm\")
(load \"${ELAB_DIR}/generics.scm\")
(load \"${ELAB_DIR}/elab-util.scm\")
(load \"${ELAB_DIR}/interp.scm\") 
(load \"${ELAB_DIR}/elab-const.scm\")
(load \"${ELAB_DIR}/elab-resolve.scm\")
(load \"${ELAB_DIR}/elab-typecheck.scm\")
(load \"${ELAB_DIR}/elaborate.scm\")
(elab-set-parser! \"${CAST3FE}\")
(elab-set-search-path! (list \"${MIPS_DIR}\" \".\"))
(elab-reset-caches!)
(set! *elab-errors* (quote ()))
(define *sexp* (call-with-input-file \"${PARSED}\" (lambda (p) (read p))))
(define *flat* (elaborate *sexp*))
(call-with-output-file \"${ELAB}\" (lambda (p) (write *flat* p)))
" 2>/dev/null

# Step 2b: Parse auxiliary files
AUX_LOAD=""
AUX_CLEANUP=""
for auxfile in "$MIPS_DIR"/*.cast3; do
    auxbase="$(basename "$auxfile" .cast3)"
    [ "$auxbase" = "MipsSeq" ] && continue
    case "$auxbase" in REFERENCE_*|SignExt|MipsSeqTest|ResetDriver) continue ;; esac
    auxparsed="/tmp/bench_aux_${auxbase}_$$.sexp"
    "$CAST3FE" "$auxfile" > "$auxparsed" 2>/dev/null || continue
    if [ -s "$auxparsed" ]; then
        AUX_LOAD="${AUX_LOAD}(let ((s (call-with-input-file \"${auxparsed}\" (lambda (p) (read p))))) (register-func-defs-from-parsed! s) (register-record-types-from-parsed! s) (set! *mips-constants* (append (extract-const-defs s) *mips-constants*)) (set! *mips-aux-parsed* (cons s *mips-aux-parsed*)))"
        AUX_CLEANUP="$AUX_CLEANUP $auxparsed"
    fi
done

# Step 3: Run interpreter
"$MSCHEME" -e "
(load \"${ELAB_DIR}/cast3-accessors.scm\")
(load \"${ELAB_DIR}/interp.scm\")
(load \"${CAST3_ROOT}/designs/minimips/src/mips-interp.scm\")
(load \"${ELAB_DIR}/run-mips.scm\")
(set! *interp-source-dir* \"${MIPS_DIR}\")

;; Load parsed output and register
(mips-load-parsed! \"${PARSED}\")
(register-func-defs-from-parsed! *mips-parsed*)
(set! *mips-constants* (dedup-constants-last-wins
  (append (extract-const-defs *mips-parsed*) *mips-constants*)))
${AUX_LOAD}
;; Load elaborated design
(mips-load-elaborated! \"${ELAB}\")
;; No inject-hex-load — readHexInts in the CHP body handles it
;; Constants setup
(set! *mips-constants*
  (append (list (cons \"N\" 32)
                (cons \"MASK\" 4294967295)
                (cons \"SIGN_BIT\" 2147483648)
                (cons \"MipsArith.MASK\" 4294967295)
                (cons \"MipsArith.SIGN_BIT\" 2147483648)
                (cons \"ArithOps.MASK\" 4294967295)
                (cons \"ArithOps.SIGN_BIT\" 2147483648))
          *mips-constants*))
(set! *mips-constants* (dedup-constants-last-wins *mips-constants*))
(resolve-set-constants-from! *mips-parsed*)
(for-each resolve-set-constants-from! *mips-aux-parsed*)
;; Add qualified aliases
(let ((new-quals (quote ())))
  (for-each
   (lambda (c)
     (let ((name (car c)) (val (cdr c)))
       (if (not (let scan ((i 0))
                  (if (>= i (string-length name)) #f
                      (if (char=? (string-ref name i) #\\.) #t
                          (scan (+ i 1))))))
           (begin
             (set! new-quals (cons (cons (string-append \"MipsTypes.\" name) val) new-quals))
             (set! new-quals (cons (cons (string-append \"MipsExecute.\" name) val) new-quals))
             (set! new-quals (cons (cons (string-append \"MipsArith.\" name) val) new-quals))))))
   *mips-constants*)
  (set! *mips-constants* (append new-quals *mips-constants*)))
;; Run with RESET input
(run-single-process *mips-elaborated* (quote ((\"RESET\" 1))) ${MAX_STEPS})
" 2>&1 | grep -v "^WARNING:\|^CHP-3 interpreter\|^  (test-\|^=== \|^Process: \|^  \[.*\]\|^mips-interp\|^run-mips\|^  (run-\|^Reading \|^Registered \|^Total constants\|^Loaded e\|^Injected \|^---"

# Cleanup
rm -f "$PARSED" "$ELAB" $AUX_CLEANUP "$MIPS_DIR/program.hex"
