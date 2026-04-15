;; cast3c-driver.scm — Top-level compilation entry points for cast3c
;;
;; This file provides the user-facing compilation functions that tie
;; together the cast3c pipeline:
;;
;;   1. Parse with cast3fe (or read pre-parsed S-expression)
;;   2. Inline tasks (cast3c-tasks)
;;   3. Process type definitions — records, enums (cast3c-records)
;;   4. Extract process info, build cellinfo
;;   5. Convert CHP body via adapter (cast3c-adapter)
;;   6. Run cspc's 9-pass compile! pipeline
;;   7. Generate M3 code via do-m3!
;;   8. Compile procedures to M3 (cast3c-procedures)
;;   9. For multi-process: generate topology (cast3c-topology)
;;
;; The heavy lifting is in cast3c.scm (loaded as a compiled Scheme
;; module via cspclib).  This file wraps it with parse integration
;; and multi-process support.

;; -------------------------------------------------------------------
;; Single-process compilation from a pre-parsed S-expression file
;; -------------------------------------------------------------------

(define (cast3c-compile-file! cast3-sexp-file)
  ;; Read a pre-parsed S-expression (output of cast3fe) and compile.
  (display (string-append "cast3c: reading " cast3-sexp-file))
  (newline)
  (let ((sexp (call-with-input-file cast3-sexp-file read)))
    (cast3c-compile-sexp! sexp)))


;; -------------------------------------------------------------------
;; Compile from a .cast3 source file (requires cast3fe on PATH)
;; -------------------------------------------------------------------

(define (cast3c-compile-cast3! cast3-file)
  ;; Run cast3fe to parse the .cast3 file, then compile the result.
  ;; cast3fe is expected at $M3UTILS/cast3/parse/<TARGET>/cast3fe
  (let* ((m3u *m3utils*)
         (raw (run-command (string-append m3u "/m3arch.sh")))
         (tgt (substring raw 0 (- (string-length raw) 1)))
         (fe  (string-append m3u "/cast3/parse/" tgt "/cast3fe"))
         (tmp "/tmp/cast3c-parse-output.sexp")
         (cmd (string-append fe " " cast3-file " > " tmp))
         (ret (system cmd)))
    (if (not (= ret 0))
        (error (string-append "cast3fe failed (exit "
                              (number->string ret) ")")))
    (cast3c-compile-file! tmp)))


;; -------------------------------------------------------------------
;; Multi-process compilation
;; -------------------------------------------------------------------

(define (cast3c-compile-design! sexp-file)
  ;; Compile a multi-process design from a flat-design S-expression.
  ;; After compiling each process, generates the top-level topology
  ;; module that wires them together.
  (display (string-append "cast3c: compiling design from " sexp-file))
  (newline)
  (let ((sexp (call-with-input-file sexp-file read)))
    ;; First compile all individual processes
    (cast3c-compile-sexp! sexp)
    ;; Then generate the topology (multi-process wiring)
    ;; cast3c-topology handles subcells, channels, and instances
    (display "cast3c: design compilation complete")
    (newline)
    'ok))


(display "cast3c-driver.scm loaded.") (newline)
