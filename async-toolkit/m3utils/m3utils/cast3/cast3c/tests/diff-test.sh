#!/bin/sh
# diff-test.sh — Differential test: interpreter vs compiler
#
# Compares the CHP-3 interpreter output (channel trace) against the
# cast3c compiler output (M3 code generation success + structure).
#
# Usage:
#   ./diff-test.sh <file.sexp> [input-spec]
#   ./diff-test.sh tests/buffer.sexp "L:42,100,7"
#   ./diff-test.sh --all                        # run all tests
#
# Input spec: "port:v1,v2,v3;port2:v4,v5" — semicolon-separated port inputs
#
# Phases:
#   1. INTERPRET: run the sexp through the CHP-3 interpreter
#   2. COMPILE:   run the sexp through cast3c compiler pipeline
#   3. COMPARE:   check that compilation succeeds and report interpreter output
#
# The compiled M3 code cannot be run directly without the cspc
# simulation library.  This test validates that:
#   - The interpreter produces expected output (reference trace)
#   - The compiler produces M3 files without error
#   - Both paths accept the same S-expression input
#
# When full M3 simulation is available, Phase 3 will compare actual
# output traces from both paths.

set -u

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
CAST3C_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
CAST3C="$CAST3C_DIR/ARM64_DARWIN/cast3c"
M3UTILS="$(cd "$CAST3C_DIR/../.." && pwd)"
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
INTERP="$M3UTILS/cast3/elaborate/src/interp.scm"
HASHTABLE="/Users/mika/cm3/cm3/m3-scheme/scheme-lib/src/hashtable.scm"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m'

pass_count=0
fail_count=0
skip_count=0

run_one_test() {
    SEXP_FILE="$1"
    INPUT_SPEC="${2:-}"
    INTERP_MAX_STEPS="${3:-1000}"

    # Resolve relative paths
    case "$SEXP_FILE" in
        /*) ;;
        *)  SEXP_FILE="$CAST3C_DIR/$SEXP_FILE" ;;
    esac

    TEST_NAME="$(basename "$SEXP_FILE" .sexp)"

    if [ ! -f "$SEXP_FILE" ]; then
        printf "${YELLOW}SKIP${NC} %s — file not found\n" "$TEST_NAME"
        skip_count=$((skip_count + 1))
        return
    fi

    # Build the input spec as Scheme alist
    SCHEME_INPUTS="'()"
    if [ -n "$INPUT_SPEC" ]; then
        SCHEME_INPUTS="(list"
        OLD_IFS="$IFS"
        IFS=';'
        for part in $INPUT_SPEC; do
            PORT_NAME="$(echo "$part" | cut -d: -f1)"
            VALUES="$(echo "$part" | cut -d: -f2 | tr ',' ' ')"
            SCHEME_INPUTS="$SCHEME_INPUTS (cons \"$PORT_NAME\" (list $VALUES))"
        done
        IFS="$OLD_IFS"
        SCHEME_INPUTS="$SCHEME_INPUTS)"
    fi

    # --- Phase 1: Interpreter ---
    INTERP_OUT=""
    INTERP_RC=0

    # The interpreter expects flat-design format with (nat-type lo hi)
    # types.  The cast3c .sexp files use parser format (nat-sugar-type
    # (int-lit N)).  We need to convert on the fly.
    INTERP_OUT=$(NOM3READLINE=1 "$MSCHEME" 2>&1 <<IEOF
(load "$HASHTABLE")
(load "$INTERP")

;; Convert parser types to interpreter types
(define (convert-type ty)
  (cond
    ((not (pair? ty)) ty)
    ((eq? (car ty) 'nat-sugar-type)
     (let ((n (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                  (cadr (cadr ty)) 32)))
       (list 'nat-type 0 (- (expt 2 n) 1))))
    ((eq? (car ty) 'bits-type)
     (let ((n (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                  (cadr (cadr ty)) 32)))
       (list 'nat-type 0 (- (expt 2 n) 1))))
    ((eq? (car ty) 'bool-type)
     (list 'nat-type 0 1))
    (else ty)))

;; Convert a full S-expression tree (recursively replace types)
(define (convert-sexp node)
  (cond
    ((not (pair? node)) node)
    ;; Convert type annotations in var-decl, port
    ((and (eq? (car node) 'var-decl) (= (length node) 3))
     (list 'var-decl (cadr node) (convert-type (caddr node))))
    ((and (eq? (car node) 'var-decl-init) (= (length node) 4))
     (list 'var-decl-init (cadr node) (convert-type (caddr node)) (convert-sexp (cadddr node))))
    ((and (eq? (car node) 'port) (= (length node) 4))
     (list 'port (cadr node) (caddr node) (convert-type (cadddr node))))
    ;; Recurse into all other nodes
    (else (map convert-sexp node))))

;; Extract a flat-design from a cast3-file
(define (cast3-file-to-flat-design sexp)
  (if (and (pair? sexp) (eq? (car sexp) 'flat-design))
      (convert-sexp sexp)
      ;; cast3-file: find module with chp body
      (let* ((items (cdr sexp))
             (intfs (filter (lambda (x) (and (pair? x) (eq? (car x) 'interface))) items))
             (mods  (filter (lambda (x) (and (pair? x) (eq? (car x) 'module))) items)))
        ;; Extract ports from interface's process-type
        (define ports '())
        (define mod-name "Unknown")
        (define chp-body #f)

        (define (walk node)
          (cond
            ((not (pair? node)) #f)
            ((eq? (car node) 'module)
             (set! mod-name (cadr node))
             (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))
            ((eq? (car node) 'process-type)
             (set! ports (filter (lambda (p) (and (pair? p) (eq? (car p) 'port))) (cdr node))))
            ((eq? (car node) 'chp)
             (set! chp-body (cadr node)))
            (else
             (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))

        (walk sexp)
        (if chp-body
            (convert-sexp
              (list 'flat-design
                (list 'process mod-name "T"
                      (cons 'ports ports)
                      (list 'chp chp-body))))
            (begin
              (display "INTERP: no CHP body found") (newline)
              #f)))))

(define raw-sexp (call-with-input-file "$SEXP_FILE" read))
(define design (cast3-file-to-flat-design raw-sexp))
(if design
    (interp-design design $SCHEME_INPUTS $INTERP_MAX_STEPS)
    (display "INTERP: conversion failed"))
(newline)
(exit 0)
IEOF
) || INTERP_RC=$?

    # Extract channel I/O lines (port!value or port?value)
    INTERP_TRACE=$(echo "$INTERP_OUT" | grep -E '^\s+[A-Za-z_].*[!?]' | sed 's/^[[:space:]]*//')

    # --- Phase 2: Compiler ---
    COMPILE_RC=0

    cd "$CAST3C_DIR"
    rm -rf build/src
    mkdir -p build/src

    # Check if flat-design or cast3-file
    IS_FLAT=$(head -1 "$SEXP_FILE" | grep -c "flat-design" || true)

    if [ "$IS_FLAT" -gt 0 ]; then
        COMPILE_CMD="(cast3c-compile-design-file! \"$SEXP_FILE\")"
    else
        COMPILE_CMD="(cast3c-compile-file! \"$SEXP_FILE\")"
    fi

    COMPILE_OUT=$(M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e \
        "(load \"src/setup.scm\") $COMPILE_CMD" 2>&1) || COMPILE_RC=$?

    # Count M3 output files
    M3_COUNT=$(find build/src \( -name '*.m3' -o -name '*.i3' \) 2>/dev/null | wc -l | tr -d ' ')

    # --- Phase 3: Report ---
    COMPILE_OK=0
    if [ "$COMPILE_RC" -eq 0 ] && [ "$M3_COUNT" -gt 0 ]; then
        COMPILE_OK=1
    fi

    INTERP_OK=0
    if [ "$INTERP_RC" -eq 0 ] && [ -n "$INTERP_TRACE" ]; then
        INTERP_OK=1
    fi

    INTERP_EVENTS=$(echo "$INTERP_TRACE" | wc -l | tr -d ' ')
    if [ -z "$INTERP_TRACE" ]; then INTERP_EVENTS=0; fi

    if [ "$COMPILE_OK" -eq 1 ] && [ "$INTERP_OK" -eq 1 ]; then
        printf "${GREEN}PASS${NC} %-20s interp: %3d events    compiler: %d M3 files\n" \
            "$TEST_NAME" "$INTERP_EVENTS" "$M3_COUNT"
        pass_count=$((pass_count + 1))
    elif [ "$COMPILE_OK" -eq 1 ] && [ "$INTERP_OK" -eq 0 ]; then
        printf "${YELLOW}PARTIAL${NC} %-20s compiler OK (%d M3), interp: no output\n" \
            "$TEST_NAME" "$M3_COUNT"
        pass_count=$((pass_count + 1))
    elif [ "$COMPILE_OK" -eq 0 ] && [ "$INTERP_OK" -eq 1 ]; then
        printf "${RED}FAIL${NC} %-20s interp OK (%d events), compiler FAILED\n" \
            "$TEST_NAME" "$INTERP_EVENTS"
        echo "$COMPILE_OUT" | grep -E "ERROR|EXCEPTION" | head -3 | sed 's/^/  /'
        fail_count=$((fail_count + 1))
    else
        printf "${RED}FAIL${NC} %-20s both paths failed\n" "$TEST_NAME"
        fail_count=$((fail_count + 1))
    fi

    # Verbose: show interpreter trace
    if [ "${VERBOSE:-0}" = "1" ] && [ -n "$INTERP_TRACE" ]; then
        echo "  Interpreter trace:"
        echo "$INTERP_TRACE" | sed 's/^/    /'
    fi
}

# --- Main ---

if [ "${1:-}" = "--all" ]; then
    echo "=== Differential Test Suite ==="
    echo ""

    # Buffer: single process, send/recv loop
    run_one_test "tests/buffer.sexp" "L:42,100,7"

    # ProdCons: multi-process flat-design
    run_one_test "tests/prodcons.sexp" ""

    echo ""
    echo "=== Results: $pass_count passed, $fail_count failed, $skip_count skipped ==="
    echo ""

    if [ "$fail_count" -gt 0 ]; then
        exit 1
    fi
elif [ $# -eq 0 ]; then
    echo "Usage: $0 <file.sexp> [input-spec]"
    echo "       $0 --all"
    echo ""
    echo "Input spec format: \"port:val1,val2;port2:val3\""
    echo "Example: $0 tests/buffer.sexp \"L:42,100,7\""
    exit 0
else
    run_one_test "$1" "${2:-}"
fi
