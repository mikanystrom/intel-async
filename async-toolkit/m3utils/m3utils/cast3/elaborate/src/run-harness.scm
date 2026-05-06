;;; run-harness.scm — Multi-process MiniMIPS harness runner
;;;
;;; Loads the flat-design from mips_harness.cast3, creates sproc records
;;; for CPU (MipsSeq), Loader, and ResultSink, wires them through
;;; channels, and runs the multi-process scheduler.
;;;
;;; Usage:
;;;   (load "run-harness.scm")
;;;   (run-harness "/path/to/trivial.hex")

;; ====================================================================
;; 1. Extract CHP body from a process in the flat-design
;; ====================================================================

(define (find-process-in-design design mod-name)
  ;; Find (process "modname" "T" (ports ...) (chp ...)) in flat-design
  (let loop ((items (cdr design)))
    (cond
      ((null? items) #f)
      ((and (pair? (car items))
            (eq? (car (car items)) 'process)
            (string=? (cadr (car items)) mod-name))
       (car items))
      (else (loop (cdr items))))))

(define (process-chp-body proc)
  ;; Extract the CHP body: (chp (seq ...)) → (seq ...)
  (let loop ((blocks (cddddr proc)))
    (cond
      ((null? blocks) #f)
      ((and (pair? (car blocks)) (eq? (car (car blocks)) 'chp))
       ;; chp block: (chp stmt1 stmt2 ...)
       ;; If single stmt, return it; if multiple, wrap in seq
       (let ((stmts (cdr (car blocks))))
         (if (= (length stmts) 1) (car stmts)
             (cons 'sequence stmts))))
      (else (loop (cdr blocks))))))

;; ====================================================================
;; 2. Build the multi-process simulation
;; ====================================================================

(define (run-harness hex-path)
  (begin
    (display "=== MiniMIPS Multi-Process Harness ===") (newline)
    (display (string-append "Hex file: " hex-path)) (newline)

    ;; Step 1: Parse individual source files and elaborate them
    ;; We already have them loaded from the test script.
    ;; The flat-design has Loader, ResultSink, MipsHarness processes.

    ;; Step 2: Extract CHP bodies
    (let* ((loader-proc (find-process-in-design *harness-flat* "Loader"))
           (sink-proc   (find-process-in-design *harness-flat* "ResultSink"))
           (cpu-proc    (find-process-in-design *harness-flat* "MipsSeq")))

      ;; If MipsSeq wasn't elaborated as a top-level process, use the
      ;; separately elaborated one
      (if (not cpu-proc)
          (begin
            (display "MipsSeq not in harness flat-design; using separate elaboration") (newline)
            (set! cpu-proc (find-process-in-design *cpu-flat* "MipsSeq"))))

      (if (not loader-proc)
          (error "Loader process not found in flat-design"))
      (if (not sink-proc)
          (error "ResultSink process not found in flat-design"))
      (if (not cpu-proc)
          (error "MipsSeq process not found"))

      (let ((loader-chp (process-chp-body loader-proc))
            (sink-chp   (process-chp-body sink-proc))
            (cpu-chp    (process-chp-body cpu-proc)))

        (if (not loader-chp) (error "No CHP body in Loader"))
        (if (not sink-chp)   (error "No CHP body in ResultSink"))
        (if (not cpu-chp)    (error "No CHP body in MipsSeq"))

        ;; Step 3: Create sproc records
        ;; Channel names: addr_chan, data_chan, result_chan
        ;; The CPU uses port names: LoadAddr, LoadData, Result
        ;; The Loader uses port names: Addr, Data
        ;; The ResultSink uses port name: In
        ;;
        ;; We need to alias these to the channel names.
        ;; Strategy: rename port references in the CHP bodies.

        (let* ((cpu-body (rename-ports cpu-chp
                           '(("LoadAddr" . "addr_chan")
                             ("LoadData" . "data_chan")
                             ("Result"   . "result_chan"))))
               (loader-body (rename-ports loader-chp
                              '(("Addr" . "addr_chan")
                                ("Data" . "data_chan"))))
               (sink-body (rename-ports sink-chp
                            '(("In" . "result_chan"))))
               ;; Create sproc records
               (cpu-sproc    (make-sproc "CPU" cpu-body))
               (loader-sproc (make-sproc "Loader" loader-body))
               (sink-sproc   (make-sproc "Sink" sink-body)))

          ;; Step 4: Inject hex loading into Loader's CHP body.
          ;; The body is (seq var-decl... loop...).  We insert
          ;; (foreign-call "read_hex_file" hex imem) after var-decls.
          (let ((loader-body-injected
                 (inject-foreign-call-after-decls
                  loader-body hex-path "imem")))

            ;; Rebuild sprocs with injected body
            (set! loader-sproc (make-sproc "Loader" loader-body-injected))

            ;; Step 5: Run the multi-process scheduler
            (display "--- Running 3-process simulation ---") (newline)
            (run-multi-process
              (list cpu-sproc loader-sproc sink-sproc)
              1000000)))))))

;; ====================================================================
;; 3. Inject hex loading into a seq body
;; ====================================================================

;; Insert (foreign-call "read_hex_file" (string-lit path) (ident arr))
;; into a (seq ...) form, after all var-decl/var-decl-init statements
;; but before the first non-decl statement.
(define (inject-foreign-call-after-decls body hex-path arr-name)
  (if (and (pair? body) (memq (car body) '(seq sequence)))
      (let split ((stmts (cdr body)) (decls '()))
        (cond
          ((null? stmts)
           ;; All decls, inject at end
           (cons 'sequence (append (reverse decls)
                              (list (list 'foreign-call "read_hex_file"
                                          (list 'string-lit hex-path)
                                          (list 'id (string->symbol arr-name)))))))
          ((and (pair? (car stmts))
                (memq (car (car stmts)) '(var-decl var-decl-init var1)))
           (split (cdr stmts) (cons (car stmts) decls)))
          (else
           ;; First non-decl: inject before it
           (cons 'sequence (append (reverse decls)
                              (list (list 'foreign-call "read_hex_file"
                                          (list 'string-lit hex-path)
                                          (list 'id (string->symbol arr-name))))
                              stmts)))))
      ;; Not a seq — wrap in seq with the foreign-call first
      (list 'sequence
            (list 'foreign-call "read_hex_file"
                  (list 'string-lit hex-path)
                  (list 'id (string->symbol arr-name)))
            body)))

;; ====================================================================
;; 4. Port renaming in S-expression trees
;; ====================================================================

;; Rename port references: (ident "OldName") → (ident "NewName")
;; and (send (ident "Old") ...) → (send (ident "New") ...)
;; mapping is alist of ("OldName" . "NewName")
(define (rename-ports sexp mapping)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (ident "name") — check if it's a port name to rename
    ((and (memq (car sexp) '(ident id))
          (let ((n (cadr sexp))) (string? (if (symbol? n) (symbol->string n) n))))
     (let* ((raw (cadr sexp))
            (name (if (symbol? raw) (symbol->string raw) raw))
            (m (assoc name mapping)))
       (if m (list 'id (string->symbol (cdr m))) sexp)))
    ;; Recurse
    (else (map (lambda (x) (rename-ports x mapping)) sexp))))

;; ====================================================================
;; 4. Global state (set by the test script)
;; ====================================================================

(define *harness-flat* #f)   ;; flat-design from mips_harness.cast3
(define *cpu-flat* #f)       ;; flat-design from mips_seq.cast3 (separate)

(display "run-harness.scm loaded.") (newline)
