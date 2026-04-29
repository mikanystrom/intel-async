;; cast3c-procedures.scm — CHP-3 procedure support
;;
;; Extracts procedure definitions from the flat-design.
;; Procedure BODIES are compiled by the same block compiler
;; that compiles process bodies — NOT by a parallel compiler.

;; ===================================================================
;; 1. Extract procedures from a flat-design S-expression
;; ===================================================================

(define (cast3c-extract-procedures sexp)
  (cond
    ((not (pair? sexp)) '())
    ((or (eq? (car sexp) 'chp-proc-def)
         (eq? (car sexp) 'func-def))
     (list sexp))
    (else
     (apply append (map cast3c-extract-procedures (cdr sexp))))))

;; Known procedure names — set during compilation so the
;; block compiler can distinguish proc names from locals.
(define *cast3c-known-proc-names* '())

;; Alias used by cast3c-topology.scm
(define cast3c-compile-procedures #f)

(display "cast3c-procedures.scm loaded.") (newline)
