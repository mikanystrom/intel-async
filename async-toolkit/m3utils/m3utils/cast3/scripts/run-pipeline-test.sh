#!/bin/sh
# run-pipeline-test.sh — Run the 7-process MIPS pipeline
set -e

CAST3_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ELAB_DIR="$CAST3_ROOT/elaborate/src"
MSCHEME="/Users/mika/cm3/install/bin/mscheme"
CAST3FE="$CAST3_ROOT/parse/ARM64_DARWIN/cast3fe"
PIPE_DIR="$CAST3_ROOT/designs/minimips/pipeline"

HEX_FILE="$1"
if [ -z "$HEX_FILE" ]; then
    echo "Usage: $0 <hex-file-or-test-name>" >&2; exit 1
fi
if [ ! -f "$HEX_FILE" ]; then
    for c in "$CAST3_ROOT/tests/interp/hex/${HEX_FILE}.hex" \
             "$CAST3_ROOT/../csp/mips/tests/${HEX_FILE}.hex"; do
        [ -f "$c" ] && HEX_FILE="$c" && break
    done
fi
[ ! -f "$HEX_FILE" ] && echo "Not found: $1" >&2 && exit 1
HEX_FILE="$(cd "$(dirname "$HEX_FILE")" && pwd)/$(basename "$HEX_FILE")"

echo "=== MIPS Pipeline Test ==="
echo "Hex: $HEX_FILE"

# Parse all 7 process files
echo "Step 1: Parsing 7 processes..."
for name in fetch decode execute memstage writeback regfile datamem; do
    "$CAST3FE" "$PIPE_DIR/minimips_${name}.cast3" > "/tmp/pipe_${name}_$$.sexp" 2>/dev/null
done

# Elaborate all 7
echo "Step 2: Elaborating..."
"$MSCHEME" -e "
(load \"${ELAB_DIR}/types.scm\")
(load \"${ELAB_DIR}/env.scm\")
(load \"${ELAB_DIR}/generics.scm\")
(load \"${ELAB_DIR}/elaborate.scm\")
(elab-set-parser! \"${CAST3FE}\")
(elab-set-search-path! (list \"${PIPE_DIR}\" \".\"))
(define (elab-one name)
  (set! *elab-parsed-files* (quote ()))
  (set! *elab-loading-files* (quote ()))
  (set! *elab-errors* (quote ()))
  (let* ((sfile (string-append \"/tmp/pipe_\" name \"_$$.sexp\"))
         (sexp (call-with-input-file sfile (lambda (p) (read p))))
         (flat (elaborate sexp)))
    (call-with-output-file (string-append \"/tmp/pipe_\" name \"_elab_$$.sexp\")
      (lambda (p) (write flat p)))))
(for-each elab-one (list \"fetch\" \"decode\" \"execute\" \"memstage\" \"writeback\" \"regfile\" \"datamem\"))
(display \"All 7 elaborated.\")
(newline)
" 2>/dev/null

# Run the 7-process pipeline
echo "Step 3: Running 7-process pipeline..."
"$MSCHEME" -e "
(load \"${ELAB_DIR}/interp.scm\")
(load \"${ELAB_DIR}/interp-mips.scm\")
(load \"${ELAB_DIR}/run-mips.scm\")

;; Load each elaborated flat-design and extract the CHP body
(define (load-flat name)
  (call-with-input-file (string-append \"/tmp/pipe_\" name \"_elab_$$.sexp\")
    (lambda (p) (read p))))

(define (get-chp flat)
  ;; (flat-design (process mod type (ports ...) (chp body)))
  (let* ((proc (cadr flat))
         (blocks (cddddr proc)))
    (let loop ((bs blocks))
      (if (null? bs) #f
          (if (and (pair? (car bs)) (eq? (caar bs) 'chp))
              (let ((stmts (cdr (car bs))))
                (if (= (length stmts) 1) (car stmts) (cons 'seq stmts)))
              (loop (cdr bs)))))))

;; Also extract procedure defs from parsed files
(define (load-parsed name)
  (call-with-input-file (string-append \"/tmp/pipe_\" name \"_$$.sexp\")
    (lambda (p) (read p))))

;; Register procs+constants from execute (has helper procedures)
(register-func-defs-from-parsed! (load-parsed \"execute\"))
(set! *mips-constants* (extract-const-defs (load-parsed \"execute\")))

;; Port-to-channel mapping for each process
;; Based on minimips_pipeline_top.cast3 instance bindings
(define fetch-map '(
  (\"FdPc\" . \"fd_pc\") (\"FdInstr\" . \"fd_instr\")
  (\"WbTaken\" . \"wb_taken\") (\"WbTarget\" . \"wb_target\")))

(define decode-map '(
  (\"FdPc\" . \"fd_pc\") (\"FdInstr\" . \"fd_instr\")
  (\"DePc\" . \"de_pc\") (\"DeInstr\" . \"de_instr\")
  (\"DeRsVal\" . \"de_rs_val\") (\"DeRtVal\" . \"de_rt_val\") (\"DeImm\" . \"de_imm\")
  (\"RsReq\" . \"rs_req\") (\"RsResp\" . \"rs_resp\")
  (\"RtReq\" . \"rt_req\") (\"RtResp\" . \"rt_resp\")))

(define execute-map '(
  (\"DePc\" . \"de_pc\") (\"DeInstr\" . \"de_instr\")
  (\"DeRsVal\" . \"de_rs_val\") (\"DeRtVal\" . \"de_rt_val\") (\"DeImm\" . \"de_imm\")
  (\"EmResult\" . \"em_result\") (\"EmStoreData\" . \"em_store_data\")
  (\"EmDest\" . \"em_dest\") (\"EmRw\" . \"em_rw\") (\"EmMemop\" . \"em_memop\")
  (\"EmTaken\" . \"em_taken\") (\"EmTarget\" . \"em_target\")))

(define memstage-map '(
  (\"EmResult\" . \"em_result\") (\"EmStoreData\" . \"em_store_data\")
  (\"EmDest\" . \"em_dest\") (\"EmRw\" . \"em_rw\") (\"EmMemop\" . \"em_memop\")
  (\"EmTaken\" . \"em_taken\") (\"EmTarget\" . \"em_target\")
  (\"MwResult\" . \"mw_result\") (\"MwDest\" . \"mw_dest\")
  (\"MwRw\" . \"mw_rw\") (\"MwTaken\" . \"mw_taken\") (\"MwTarget\" . \"mw_target\")
  (\"DmOp\" . \"dm_op\") (\"DmAddr\" . \"dm_addr\")
  (\"DmWdata\" . \"dm_wdata\") (\"DmRdata\" . \"dm_rdata\")))

(define writeback-map '(
  (\"MwResult\" . \"mw_result\") (\"MwDest\" . \"mw_dest\")
  (\"MwRw\" . \"mw_rw\") (\"MwTaken\" . \"mw_taken\") (\"MwTarget\" . \"mw_target\")
  (\"WbWen\" . \"wb_wen\") (\"WbWreg\" . \"wb_wreg\") (\"WbWval\" . \"wb_wval\")
  (\"WbTaken\" . \"wb_taken\") (\"WbTarget\" . \"wb_target\")))

(define regfile-map '(
  (\"RsReq\" . \"rs_req\") (\"RsResp\" . \"rs_resp\")
  (\"RtReq\" . \"rt_req\") (\"RtResp\" . \"rt_resp\")
  (\"WbWen\" . \"wb_wen\") (\"WbWreg\" . \"wb_wreg\") (\"WbWval\" . \"wb_wval\")))

(define datamem-map '(
  (\"DmOp\" . \"dm_op\") (\"DmAddr\" . \"dm_addr\")
  (\"DmWdata\" . \"dm_wdata\") (\"DmRdata\" . \"dm_rdata\")))

;; Rename ports in S-expression
(define (rename-ports sexp mapping)
  (cond
    ((not (pair? sexp)) sexp)
    ((and (eq? (car sexp) 'ident) (string? (cadr sexp)))
     (let ((m (assoc (cadr sexp) mapping)))
       (if m (list 'ident (cdr m)) sexp)))
    (else (map (lambda (x) (rename-ports x mapping)) sexp))))

;; Inject hex loading into Fetch's CHP body
(define (inject-hex-into-body body hex-path arr-name)
  (if (and (pair? body) (eq? (car body) 'seq))
      (let split ((stmts (cdr body)) (decls (quote ())))
        (cond
          ((null? stmts)
           (cons 'seq (append (reverse decls)
                              (list (list 'foreign-call \"read_hex_file\"
                                          (list 'string-lit hex-path)
                                          (list 'ident arr-name))))))
          ((and (pair? (car stmts))
                (memq (car (car stmts)) (quote (var-decl var-decl-init))))
           (split (cdr stmts) (cons (car stmts) decls)))
          (else
           (cons 'seq (append (reverse decls)
                              (list (list 'foreign-call \"read_hex_file\"
                                          (list 'string-lit hex-path)
                                          (list 'ident arr-name)))
                              stmts)))))
      (list 'seq
            (list 'foreign-call \"read_hex_file\"
                  (list 'string-lit hex-path) (list 'ident arr-name))
            body)))

;; Build all 7 sprocs
(display \"Building 7 sproc records...\")
(newline)

(define fetch-chp    (rename-ports (get-chp (load-flat \"fetch\"))    fetch-map))
(define decode-chp   (rename-ports (get-chp (load-flat \"decode\"))   decode-map))
(define execute-chp  (rename-ports (get-chp (load-flat \"execute\"))  execute-map))
(define memstage-chp (rename-ports (get-chp (load-flat \"memstage\")) memstage-map))
(define writeback-chp(rename-ports (get-chp (load-flat \"writeback\"))writeback-map))
(define regfile-chp  (rename-ports (get-chp (load-flat \"regfile\"))  regfile-map))
(define datamem-chp  (rename-ports (get-chp (load-flat \"datamem\"))  datamem-map))

;; Inject hex into Fetch
(set! fetch-chp (inject-hex-into-body fetch-chp \"${HEX_FILE}\" \"imem\"))

(define sprocs (list
  (make-sproc \"Fetch\"     fetch-chp)
  (make-sproc \"Decode\"    decode-chp)
  (make-sproc \"Execute\"   execute-chp)
  (make-sproc \"MemStage\"  memstage-chp)
  (make-sproc \"Writeback\" writeback-chp)
  (make-sproc \"RegFile\"   regfile-chp)
  (make-sproc \"DataMem\"   datamem-chp)))

(display \"--- Running 7-process pipeline ---\")
(newline)
(run-multi-process sprocs 500000)
" 2>&1

# Cleanup
rm -f /tmp/pipe_*_$$.sexp /tmp/pipe_*_elab_$$.sexp
