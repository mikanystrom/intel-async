;;; profile-mips.scm — Instrumented MIPS run for performance profiling
;;;
;;; Wraps eval-expr and interp-stmt with counters.
;;; Run AFTER loading interp.scm and mips-interp.scm.

;; Counters
(define *prof-eval-count* 0)
(define *prof-stmt-count* 0)
(define *prof-env-lookup-count* 0)
(define *prof-array-access-count* 0)
(define *prof-proc-call-count* 0)
(define *prof-sel-count* 0)
(define *prof-mips-instr-count* 0)

;; Save the mips-interp versions (already monkey-patched)
(define *profiled-eval-expr* eval-expr)
(define *profiled-interp-stmt* interp-stmt)

;; Counting wrappers
(define (eval-expr expr env channels)
  (set! *prof-eval-count* (+ *prof-eval-count* 1))
  ;; Count specific operations
  (if (pair? expr)
      (let ((tag (car expr)))
        (cond
          ((memq tag '(ident id)) (set! *prof-env-lookup-count* (+ *prof-env-lookup-count* 1)))
          ((eq? tag 'array-access) (set! *prof-array-access-count* (+ *prof-array-access-count* 1)))
          ((eq? tag 'call) (set! *prof-proc-call-count* (+ *prof-proc-call-count* 1))))))
  (*profiled-eval-expr* expr env channels))

(define (interp-stmt stmt env channels trace)
  (set! *prof-stmt-count* (+ *prof-stmt-count* 1))
  ;; Count sel/det-sel as they're expensive
  (if (pair? stmt)
      (let ((tag (car stmt)))
        (cond
          ((memq tag '(sel det-sel if nondet-if))
           (set! *prof-sel-count* (+ *prof-sel-count* 1))))))
  (*profiled-interp-stmt* stmt env channels trace))

;; Hook into the main loop to count MIPS instructions:
;; We count by detecting when pc advances (new fetch).
;; Simpler: count iterations of the main loop guard.
;; We'll detect the "assign (ident "instr") ..." in the loop body.
;; Actually, simplest: just wrap the entire run and measure.

(define (reset-profile!)
  (set! *prof-eval-count* 0)
  (set! *prof-stmt-count* 0)
  (set! *prof-env-lookup-count* 0)
  (set! *prof-array-access-count* 0)
  (set! *prof-proc-call-count* 0)
  (set! *prof-sel-count* 0)
  (set! *prof-mips-instr-count* 0))

(define (print-profile!)
  (display "\n=== PERFORMANCE PROFILE ===") (newline)
  (display (string-append "  eval-expr calls:     " (number->string *prof-eval-count*))) (newline)
  (display (string-append "  interp-stmt calls:   " (number->string *prof-stmt-count*))) (newline)
  (display (string-append "  env lookups (ident): " (number->string *prof-env-lookup-count*))) (newline)
  (display (string-append "  array accesses:      " (number->string *prof-array-access-count*))) (newline)
  (display (string-append "  procedure calls:     " (number->string *prof-proc-call-count*))) (newline)
  (display (string-append "  sel/det-sel evals:   " (number->string *prof-sel-count*))) (newline)
  (if (> *prof-eval-count* 0)
      (begin
        (display (string-append "  stmts per eval:      "
                                (number->string (quotient *prof-stmt-count*
                                                          (max 1 *prof-eval-count*))) "")) (newline))))

(define (profiled-run-mips-on-hex-with-files parsed-file elab-file hex-path)
  (reset-profile!)
  (run-mips-on-hex-with-files parsed-file elab-file hex-path)
  (print-profile!))

(display "profile-mips.scm loaded.") (newline)
