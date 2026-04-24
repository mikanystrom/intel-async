#!/bin/sh
# run-pipeline-mips.sh — Run MIPS hex tests through the 7-process pipeline.
# Usage: bash run-pipeline-mips.sh [--parallel] [test-name]
#
# Options:
#   --parallel    Compile processes in parallel (one cast3c per process).
#                 Default: sequential (one cast3c compiles all processes).
#
# This is the pipeline analogue of run-all-mips.sh (which uses MipsSeq,
# the monolithic CPU).  Here we compile the elaborated MiniMipsPipeline
# (Fetch, Decode, Execute, MemStage, Writeback, RegFile, DataMem) as
# separate compiled processes wired together via topology extraction.
set -u

export PATH="/Users/mika/cm3/install/bin:$PATH"
export CM3=yes
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
export M3UTILS="${M3UTILS:-$(cd "$SCRIPT_DIR/../../.." && pwd)}"

CAST3C_DIR="$M3UTILS/cast3/cast3c"
CAST3_ROOT="$M3UTILS/cast3"
HEX_DIR="$M3UTILS/cast3/tests/interp/hex"

# Find cast3c binary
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
    echo "ERROR: cast3c binary not found." >&2
    exit 1
fi

# Find cast3fe parser
CAST3FE=""
for p in \
    "$CAST3_ROOT/parse/ARM64_DARWIN/cast3fe" \
    "$CAST3_ROOT/parse/AMD64_LINUX/cast3fe" \
    "$MAIN_REPO/cast3/parse/ARM64_DARWIN/cast3fe" \
    "$MAIN_REPO/cast3/parse/AMD64_LINUX/cast3fe"; do
    if [ -x "$p" 2>/dev/null ]; then CAST3FE="$p"; break; fi
done
if [ -z "$CAST3FE" ]; then
    echo "ERROR: cast3fe binary not found." >&2
    exit 1
fi

# Find mscheme (needed by cast3c-driver for elaboration)
MSCHEME=""
for p in \
    "$(command -v mscheme 2>/dev/null)" \
    "/Users/mika/cm3/install/pkg/mscheme-interactive_r/ARM64_DARWIN/mscheme" \
    "/Users/mika/cm3/install/bin/mscheme"; do
    if [ -x "$p" 2>/dev/null ]; then MSCHEME="$p"; break; fi
done
export MSCHEME

# Ensure .top file
if [ ! -f "$M3UTILS/.top" ]; then
    if [ -f "$MAIN_REPO/.top" ]; then
        cp "$MAIN_REPO/.top" "$M3UTILS/.top"
    else
        echo "TOP=\"$M3UTILS\"" > "$M3UTILS/.top"
    fi
fi

PARALLEL="${PARALLEL:-0}"
TESTS=""
while [ $# -gt 0 ]; do
    case "$1" in
        --parallel) PARALLEL=1 ;;
        *) TESTS="$1" ;;
    esac
    shift
done
TESTS="${TESTS:-trivial}"
export PARALLEL

pass=0
fail=0
skip=0

for TEST in $TESTS; do
    # Pipeline-padded hex files have NOP bubbles for RAW hazard avoidance.
    # Prefer <test>-pipeline.hex if it exists; fall back to <test>.hex.
    HEX_FILE="$HEX_DIR/${TEST}-pipeline.hex"
    if [ ! -f "$HEX_FILE" ]; then
        HEX_FILE="$HEX_DIR/${TEST}.hex"
    fi
    if [ ! -f "$HEX_FILE" ]; then
        echo "SKIP $TEST — hex file not found"
        skip=$((skip + 1))
        continue
    fi

    EXPECTED=$(head -2 "$HEX_FILE" | grep "Expected" | sed 's/.*Expected output: //' || true)

    # ================================================================
    # CLEAN
    # ================================================================
    cd "$CAST3C_DIR"
    rm -rf build/src build/ARM64_DARWIN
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

    # ================================================================
    # Step 1: Elaborate pipeline, add test harness, compile
    # ================================================================
    echo "--- Elaborating MiniMipsPipeline for $TEST ---"

    # First elaborate the pipeline design
    CAST3_ROOT="$CAST3_ROOT" CAST3FE="$CAST3FE" MSCHEME="$MSCHEME" \
        bash "$CAST3_ROOT/cast3c/cast3c-driver" \
        -I "$CAST3_ROOT/designs/minimips" \
        -I "$CAST3_ROOT/designs/minimips/pipeline" \
        "$CAST3_ROOT/designs/minimips/pipeline/MiniMipsPipeline.cast3" \
        --elaborate 2>/tmp/pipeline-elab-$$.log | \
        sed -n '/^(flat-design/,$ p' > build/src/pipeline-elab.sexp
    # If the sed filter produced empty output, the ERROR lines may have
    # prevented (flat-design from appearing at line start.  Try without filter.
    if [ ! -s build/src/pipeline-elab.sexp ]; then
        CAST3_ROOT="$CAST3_ROOT" CAST3FE="$CAST3FE" MSCHEME="$MSCHEME" \
            bash "$CAST3_ROOT/cast3c/cast3c-driver" \
            -I "$CAST3_ROOT/designs/minimips" \
            -I "$CAST3_ROOT/designs/minimips/pipeline" \
            "$CAST3_ROOT/designs/minimips/pipeline/MiniMipsPipeline.cast3" \
            --elaborate 2>/tmp/pipeline-elab-$$.log | \
            grep -A 999999 '^(flat-design' > build/src/pipeline-elab.sexp
    fi

    if [ ! -s build/src/pipeline-elab.sexp ]; then
        echo "FAIL $TEST — elaboration failed"
        fail=$((fail + 1))
        continue
    fi

    # Parse MipsTypes.cast3 to get type definitions (the elaborator
    # doesn't emit type-defs, but the compiler needs them for struct tables)
    # Parse dependency modules for type/func/const definitions
    for dep in MipsTypes ArithOps MipsExecute; do
        "$CAST3FE" "$CAST3_ROOT/designs/minimips/${dep}.cast3" \
            > "build/src/${dep}-parsed.sexp" 2>/dev/null
    done

    echo "--- Compiling pipeline for $TEST ---"

    M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")

;; Load the elaborated pipeline design
(define elab-design (call-with-input-file \"build/src/pipeline-elab.sexp\" read))

;; Load parsed dependency modules for type/func definitions
(define mips-types-parsed (call-with-input-file \"build/src/MipsTypes-parsed.sexp\" read))
(define arith-ops-parsed (call-with-input-file \"build/src/ArithOps-parsed.sexp\" read))
(define mips-exec-parsed (call-with-input-file \"build/src/MipsExecute-parsed.sexp\" read))

;; Extract type-defs, func-defs, const-defs from S-expressions
(define (extract-defs sexp tag)
  (cond ((not (pair? sexp)) (quote ()))
        ((eq? (car sexp) tag) (list sexp))
        (else (apply append (map (lambda (s) (extract-defs s tag)) (cdr sexp))))))
;; Get type/func/const defs from all dependency module parses
(define type-defs (append (extract-defs mips-types-parsed (quote type-def))
                          (extract-defs mips-exec-parsed (quote type-def))
                          (extract-defs elab-design (quote type-def))))
(define func-defs (append (extract-defs mips-types-parsed (quote func-def))
                          (extract-defs arith-ops-parsed (quote func-def))
                          (extract-defs mips-exec-parsed (quote func-def))
                          (extract-defs elab-design (quote func-def))))
(define const-defs (append (extract-defs mips-types-parsed (quote const-def))
                           (extract-defs arith-ops-parsed (quote const-def))
                           (extract-defs mips-exec-parsed (quote const-def))
                           (extract-defs elab-design (quote const-def))))
;; Build a type-resolution map from ALL dependency modules.
;; Maps type names to their definitions for resolving qualified refs.
(define mips-type-map
  (let ((map (quote ())))
    (for-each (lambda (src)
      (for-each (lambda (td)
        (if (and (pair? td) (eq? (car td) (quote type-def)))
            (set! map (cons (cons (cadr td) (caddr td)) map))))
        (extract-defs src (quote type-def))))
      (list mips-types-parsed arith-ops-parsed mips-exec-parsed))
    map))

;; Build const map with resolved values.
;; ArithOps is generic (N=32 for MIPS), so MASK = 2^32 - 1 = 4294967295.
;; We include the resolved constant values directly.
(define all-const-map
  (list (cons \"MASK\" (list (quote int-lit) 4294967295))
        (cons \"SIGN_BIT\" (list (quote int-lit) 2147483648))
        (cons \"wordsize\" (list (quote int-lit) 32))
        (cons \"numregs\" (list (quote int-lit) 32))
        (cons \"jimmsize\" (list (quote int-lit) 26))
        (cons \"DMEM_SIZE\" (list (quote int-lit) 65536))
        (cons \"CP0_STATUS\" (list (quote int-lit) 12))
        (cons \"CP0_CAUSE\" (list (quote int-lit) 13))
        (cons \"CP0_EPC\" (list (quote int-lit) 14))
        (cons \"IMEM_SIZE\" (list (quote int-lit) 4096))
        (cons \"HALT_SENTINEL\" (list (quote int-lit) 3735928559))
        (cons \"EXC_VECTOR\" (list (quote int-lit) 2147483776))
        (cons \"STATUS_IE\" (list (quote int-lit) 0))
        (cons \"STATUS_EXL\" (list (quote int-lit) 1))
        (cons \"CAUSE_BD\" (list (quote int-lit) 31))
        (cons \"CAUSE_EXC_LO\" (list (quote int-lit) 2))
        (cons \"CAUSE_EXC_HI\" (list (quote int-lit) 6))))

;; Resolve qualified references in S-expressions:
;; - (field-access (ident "Mod") "member") → type or const from map
;; - (named-type "X") → type definition from type map
;; - (qualified-type "Mod" "name") → type from type map
;; - (call-qualified "Mod" "name" args...) → (call "name" args...)
(define (resolve-refs sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; Qualified field access: could be type or const
    ((and (eq? (car sexp) (quote field-access))
          (pair? (cadr sexp))
          (eq? (car (cadr sexp)) (quote ident))
          (string? (caddr sexp)))
     (let ((member (caddr sexp)))
       (cond
         ((assoc member mips-type-map) => (lambda (e) (resolve-refs (cdr e))))
         ((assoc member all-const-map) => (lambda (e) (resolve-refs (cdr e))))
         (else (map resolve-refs sexp)))))
    ;; Named type
    ((and (eq? (car sexp) (quote named-type))
          (string? (cadr sexp)))
     (let ((entry (assoc (cadr sexp) mips-type-map)))
       (if entry (resolve-refs (cdr entry)) sexp)))
    ;; Ident: resolve types and constants.
    ;; Types take priority; fall through to constants.
    ((and (eq? (car sexp) (quote ident))
          (string? (cadr sexp)))
     (cond
       ((assoc (cadr sexp) mips-type-map)
        => (lambda (e) (resolve-refs (cdr e))))
       ((assoc (cadr sexp) all-const-map)
        => (lambda (e) (resolve-refs (cdr e))))
       (else sexp)))
    ;; Qualified type
    ((and (eq? (car sexp) (quote qualified-type))
          (string? (caddr sexp)))
     (let ((entry (assoc (caddr sexp) mips-type-map)))
       (if entry (resolve-refs (cdr entry)) sexp)))
    ;; Bare ident: resolve type or const reference
    ((and (eq? (car sexp) (quote ident))
          (string? (cadr sexp)))
     (let ((name (cadr sexp)))
       (cond
         ((assoc name mips-type-map) => (lambda (e) (resolve-refs (cdr e))))
         ((assoc name all-const-map) => (lambda (e) (resolve-refs (cdr e))))
         (else sexp))))
    ;; Qualified call → dequalify
    ((eq? (car sexp) (quote call-qualified))
     (cons (quote call) (cons (caddr sexp) (map resolve-refs (cdddr sexp)))))
    ;; Fold constant arithmetic: (add/sub/mul (int-lit A) (int-lit B))
    ((memq (car sexp) (quote (add sub mul)))
     (let ((a (resolve-refs (cadr sexp)))
           (b (resolve-refs (caddr sexp))))
       (if (and (pair? a) (eq? (car a) (quote int-lit))
                (pair? b) (eq? (car b) (quote int-lit)))
           (list (quote int-lit)
                 (case (car sexp)
                   ((add) (+ (cadr a) (cadr b)))
                   ((sub) (- (cadr a) (cadr b)))
                   ((mul) (* (cadr a) (cadr b)))))
           (list (car sexp) a b))))
    (else (map resolve-refs sexp))))

;; Resolve all refs in type-defs, func-defs, and const-defs.
;; Multiple passes to handle transitive references.
(define (resolve-all items)
  (let loop ((cur items) (n 3))
    (if (= n 0) cur
        (loop (map resolve-refs cur) (- n 1)))))
(set! type-defs (resolve-all type-defs))
(set! func-defs (resolve-all func-defs))
(set! const-defs (resolve-all const-defs))

(display (string-append \"Found \" (number->string (length type-defs)) \" type-defs, \"
                        (number->string (length func-defs)) \" func-defs, \"
                        (number->string (length const-defs)) \" const-defs\"))
(newline)

;; Extract leaf processes (ones with chp blocks, PascalCase names only)
(define (has-chp? proc)
  (let check ((blocks (if (> (length proc) 4) (cdr (cdddr proc)) (quote ()))))
    (cond ((null? blocks) #f)
          ((and (pair? (car blocks)) (eq? (car (car blocks)) (quote chp))) #t)
          (else (check (cdr blocks))))))
(define (has-subcells? proc)
  (let check ((blocks (if (> (length proc) 4) (cdr (cdddr proc)) (quote ()))))
    (cond ((null? blocks) #f)
          ((and (pair? (car blocks)) (eq? (car (car blocks)) (quote subcells))) #t)
          (else (check (cdr blocks))))))
(define leaf-procs
  (filter (lambda (p) (and (pair? p) (eq? (car p) (quote process)) (has-chp? p)))
          (cdr elab-design)))

;; Find the top-level process with subcells (MiniMipsPipeline)
(define top-proc
  (let loop ((items (cdr elab-design)))
    (cond ((null? items) #f)
          ((and (pair? (car items)) (eq? (car (car items)) (quote process))
                (has-subcells? (car items)))
           (car items))
          (else (loop (cdr items))))))

(if (not top-proc)
    (begin (display \"ERROR: no top-level process with subcells found\")
           (newline) (exit 1)))

;; Extract the subcells block from the top process
(define (get-subcells proc)
  (let check ((blocks (if (> (length proc) 4) (cdr (cdddr proc)) (quote ()))))
    (cond ((null? blocks) #f)
          ((and (pair? (car blocks)) (eq? (car (car blocks)) (quote subcells)))
           (car blocks))
          (else (check (cdr blocks))))))
(define subcells-block (get-subcells top-proc))
(define subcells-items (cdr subcells-block))  ;; skip 'subcells tag

;; Build loader and sink processes (same as run-all-mips.sh)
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
(define loader-proc
  (list (quote process) \"Loader\" \"T\"
        (list (quote ports) (list (quote port) \"A\" (quote -) (list (quote bits-type) (list (quote int-lit) 32)))
                            (list (quote port) \"D\" (quote +) (list (quote bits-type) (list (quote int-lit) 32))))
        (list (quote chp) loader-chp)))

(define sink-chp
  (list (quote loop) (list (quote seq)
    (list (quote var-decl) \"v\" (list (quote bits-type) (list (quote int-lit) 32)))
    (list (quote recv) (list (quote ident) \"R\") (list (quote ident) \"v\"))
    (list (quote print) (list (quote ident) \"v\")))))
(define sink-proc
  (list (quote process) \"ResultSink\" \"T\"
        (list (quote ports) (list (quote port) \"R\" (quote -) (list (quote bits-type) (list (quote int-lit) 32))))
        (list (quote chp) sink-chp)))

;; Build the test harness subcells block.
;; Take the pipeline's channels and instances from subcells, add harness.

;; Add channels for the external ports
(define harness-channels
  (list (list (quote chan-decl) \"la\" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
        (list (quote chan-decl) \"ld\" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))
        (list (quote chan-decl) \"res\" (list (quote channel-type) (list (quote bits-type) (list (quote int-lit) 32))))))

;; Remap the pipeline instances: LoadAddr → la, LoadData → ld, Result → res
;; The topology instances bind these as channel names; we need to
;; substitute the external port names with harness channel names.
(define (remap-binding b)
  (if (and (pair? b) (eq? (car b) (quote ident)))
      (let ((name (cadr b)))
        (cond ((equal? name \"LoadAddr\") (list (quote ident) \"la\"))
              ((equal? name \"LoadData\") (list (quote ident) \"ld\"))
              ((equal? name \"Result\")   (list (quote ident) \"res\"))
              (else b)))
      b))
(define (remap-sexp sexp)
  ;; Deep remap: replace (ident "LoadAddr") etc. anywhere in the tree
  (cond ((not (pair? sexp)) sexp)
        ((and (eq? (car sexp) (quote ident)) (string? (cadr sexp)))
         (remap-binding sexp))
        (else (map remap-sexp sexp))))
(define (remap-item item)
  (if (and (pair? item) (eq? (car item) (quote instance)))
      (remap-sexp item)
      item))
(define remapped-items (map remap-item subcells-items))

;; Loader and sink instances
(define harness-instances
  (list (list (quote instance) \"loader\" (list (quote named-type) \"Loader\")
              (list (quote actuals)) (list (quote bindings) (list (quote ident) \"la\") (list (quote ident) \"ld\")))
        (list (quote instance) \"sink\" (list (quote named-type) \"ResultSink\")
              (list (quote actuals)) (list (quote bindings) (list (quote ident) \"res\")))))

;; Build the test top-level with subcells
(define test-subcells
  (cons (quote subcells) (append harness-channels remapped-items harness-instances)))
(define test-top
  (list (quote process) \"MipsTest\" \"T\" (list (quote ports)) test-subcells))

;; Build the flat-design for compilation
(define flat-design
  (append (list (quote flat-design)) type-defs func-defs const-defs
          (list loader-proc sink-proc)
          leaf-procs
          (list test-top)))

;; Write the flat-design
(let ((p (open-output-file \"build/src/mips-pipeline-test.sexp\")))
  (write flat-design p) (newline p) (close-output-port p))

;; Write per-process wrapper sexp files for parallel compilation.
(for-each (lambda (proc)
  (if (and (pair? proc) (eq? (car proc) (quote process)))
      (let* ((pname (cadr proc))
             (fname (string-append \"build/src/proc-\" pname \".sexp\"))
             (wrapper (append (list (quote flat-design))
                              type-defs func-defs const-defs
                              (list proc)))
             (p (open-output-file fname)))
        (write wrapper p) (newline p) (close-output-port p))))
  (append (list loader-proc sink-proc) leaf-procs))

;; MODE: PARALLEL=1 → write sexp files and exit; shell does the rest.
;;       Otherwise  → sequential compilation (existing path).
(if (equal? (Env.Get \"PARALLEL\") \"1\")
    (begin
      (display \"Per-process sexp files written for parallel compilation.\")
      (newline)
      (exit 0))
    (begin
      (display \"Compiling pipeline design (sequential)...\") (newline)
      (cast3c-compile-design-file! \"build/src/mips-pipeline-test.sexp\")

      ;; Generate int-type modules (deduplicated)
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
      (for-each (lambda (pname)
          (read-imports-file (string-append \"build/src/m3__\" pname \".imports\")))
        (list \"Loader\" \"ResultSink\"
              \"Fetch\" \"Decode\" \"Execute\" \"MemStage\"
              \"Writeback\" \"RegFile\" \"DataMem\"))
      (define mkwr (FileWr.Open \"build/src/int-types.mk\"))
      (define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
      (for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
      (Wr.Close mkwr)
      (display \"Generated int types from imports.\") (newline)
      (exit 0)))
" 2>&1
    COMPILE_STATUS=$?
    if [ $COMPILE_STATUS -ne 0 ]; then
        echo "FAIL $TEST — compilation failed"
        fail=$((fail + 1))
        continue
    fi

    # ================================================================
    # Step 1b: Parallel compilation (if PARALLEL=1)
    # ================================================================
    if [ "${PARALLEL:-0}" = "1" ]; then
        echo "--- Parallel compilation: forking one cast3c per process ---"
        COMPILE_HELPER="$SCRIPT_DIR/compile-one-process.sh"
        PARALLEL_FAIL=0
        PIDS=""
        for sexp_file in build/src/proc-*.sexp; do
            [ -f "$sexp_file" ] || continue
            PNAME=$(basename "$sexp_file" .sexp | sed 's/^proc-//')
            echo "  forking: $PNAME"
            CAST3C="$CAST3C" M3UTILS="$M3UTILS" \
                bash "$COMPILE_HELPER" "$sexp_file" "build/src" &
            PIDS="$PIDS $!"
        done
        # Wait for all processes
        for pid in $PIDS; do
            if ! wait $pid; then
                PARALLEL_FAIL=$((PARALLEL_FAIL + 1))
            fi
        done
        if [ $PARALLEL_FAIL -gt 0 ]; then
            echo "FAIL $TEST — $PARALLEL_FAIL process(es) failed to compile"
            fail=$((fail + 1))
            continue
        fi
        echo "--- All processes compiled in parallel ---"

        # Generate int-type modules from .imports files
        M3UTILS="$M3UTILS" NOM3READLINE=1 "$CAST3C" -e "
(load \"src/setup.scm\")
(define needed-types (quote ()))
(define (type-key entry)
  (string-append (symbol->string (car entry)) \".\" (number->string (cdr entry))))
(define seen-keys (quote ()))
(define (read-imports-file fn)
  (if (not (SchemeUtils.FileExists fn)) (begin (display (string-append \"skip: \" fn)) (newline))
  (let ((data (call-with-input-file fn read)))
    (for-each (lambda (entry)
      (if (pair? entry)
          (let ((key (type-key entry)))
            (if (not (member key seen-keys))
                (begin
                  (set! seen-keys (cons key seen-keys))
                  (set! needed-types (cons entry needed-types)))))))
      data))))
(for-each (lambda (pname)
    (read-imports-file (string-append \"build/src/m3__\" pname \".imports\")))
  (list \"Loader\" \"ResultSink\"
        \"Fetch\" \"Decode\" \"Execute\" \"MemStage\"
        \"Writeback\" \"RegFile\" \"DataMem\"))
(define mkwr (FileWr.Open \"build/src/int-types.mk\"))
(define (mkfile-write . x) (Wr.PutText mkwr (apply string-append x)))
(for-each (lambda (intf) (m3-make-intf mkfile-write intf)) needed-types)
(Wr.Close mkwr)
(display \"Generated int types from imports.\") (newline)
(exit 0)
" 2>&1 || true
    fi

    # ================================================================
    # Step 2: Build m3makefile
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
    # Include int types without SchemeStubs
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
    echo "TOP=\"$M3UTILS\"" > build/src/.top

    # CspDebug.i3 — required by CspCompiledScheduler generic instantiation
    cat > build/src/CspDebug.i3 <<'CSPDEBUG'
INTERFACE CspDebug;
CONST DebugSelect   = FALSE;
CONST DebugRecv     = FALSE;
CONST DebugSend     = FALSE;
CONST DebugProbe    = FALSE;
CONST DebugSchedule = FALSE;
CONST DebugLock     = FALSE;
END CspDebug.
CSPDEBUG

    # ================================================================
    # Step 3: Build M3
    # ================================================================
    cd build/src
    BUILD_OK=0
    if cm3 -override > /tmp/cm3-pipeline-${TEST}-$$.log 2>&1; then
        BUILD_OK=1
    fi
    cd ../..

    if [ "$BUILD_OK" -eq 0 ]; then
        echo "FAIL $TEST — M3 build failed"
        grep "error" /tmp/cm3-pipeline-${TEST}-$$.log | grep -v "warning\|already\|ignoring" | head -5
        fail=$((fail + 1))
        continue
    fi

    # ================================================================
    # Step 4: Run and extract results
    # ================================================================
    OUTPUT=$(perl -e 'alarm 30; exec @ARGV' build/ARM64_DARWIN/sim 2>&1 || true)

    VALUES=$(echo "$OUTPUT" | grep "sink:" | sed 's/.*sink: //')

    RESULT=""
    for V in $VALUES; do
        if [ "$V" = "3735928559" ]; then
            DEC="HALT"
        else
            DEC="$V"
        fi
        if [ -n "$RESULT" ]; then RESULT="$RESULT $DEC"; else RESULT="$DEC"; fi
    done

    if [ -n "$EXPECTED" ] && [ "$RESULT" = "$EXPECTED" ]; then
        echo "$TEST: $RESULT"
        pass=$((pass + 1))
    elif [ -n "$EXPECTED" ]; then
        echo "FAIL $TEST: got '$RESULT', expected '$EXPECTED'"
        fail=$((fail + 1))
    else
        echo "$TEST: $RESULT (no expected value)"
        pass=$((pass + 1))
    fi
done

echo ""
echo "=== Pipeline results: $pass ran, $fail failed, $skip skipped ==="
