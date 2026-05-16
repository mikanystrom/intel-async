;; cast3c-rangecheck.scm — Range-check insertion for checked types
;;
;; Phase B3: CHP-3 has two categories of integer types:
;;   - Unchecked: bits[W], sbits[W], nat[N] (sugar) — wrapping, no checks
;;   - Checked:   nat[lo..hi], int[lo..hi] — must stay in range
;;
;; For checked types, insert runtime range checks after arithmetic
;; in the generated M3 code.  For unchecked types, just mask (existing
;; cspc behavior).
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Type predicates
;; ===================================================================

;; Returns #t for checked types: nat[lo..hi], int[lo..hi], and
;; unbounded nat (must be non-negative at runtime).
(define (cast3c-checked-type? ty)
  (and (pair? ty)
       (or (eq? (car ty) 'nat-type)
           (eq? (car ty) 'int-type)
           ;; Unbounded nat: (integer #f #f () ()) — non-negative check
           (and (eq? (car ty) 'integer)
                (>= (length ty) 5)
                (not (caddr ty))       ;; unsigned
                (null? (cadddr ty))    ;; no width
                (null? (car (cddddr ty)))))))

;; Returns #t for unchecked types: bits[W], sbits[W], nat[N] (sugar).
;; These use wrapping arithmetic (mask to width), no runtime checks.
(define (cast3c-unchecked-type? ty)
  (and (pair? ty)
       (or (eq? (car ty) 'bits-type)
           (eq? (car ty) 'sbits-type)
           (eq? (car ty) 'nat-sugar-type))))

;; Returns (lo hi) for a checked type, or #f for unchecked types.
;; lo and hi are Scheme integers (extracted from int-lit wrappers).
(define (cast3c-type-range ty)
  (cond
    ((not (pair? ty)) #f)

    ;; nat[lo..hi]: (nat-type lo-expr hi-expr)
    ((eq? (car ty) 'nat-type)
     (let ((lo (cast3c-unwrap-int-lit (cadr ty)))
           (hi (cast3c-unwrap-int-lit (caddr ty))))
       (if (and (number? lo) (number? hi))
           (list lo hi)
           #f)))

    ;; int[lo..hi]: (int-type lo-expr hi-expr)
    ((eq? (car ty) 'int-type)
     (let ((lo (cast3c-unwrap-int-lit (cadr ty)))
           (hi (cast3c-unwrap-int-lit (caddr ty))))
       (if (and (number? lo) (number? hi))
           (list lo hi)
           #f)))

    ;; Unbounded nat: (integer #f #f () ()) — non-negative only
    ((and (eq? (car ty) 'integer)
          (>= (length ty) 5)
          (not (caddr ty))
          (null? (cadddr ty))
          (null? (car (cddddr ty))))
     (list 0 #f))  ;; #f upper bound = no upper limit

    (else #f)))

;; Unwrap a constant expression to a number.
;; Values are now bare numbers; legacy (int-lit N) wrappers are
;; accepted for backward compatibility during the transition.
(define (cast3c-unwrap-int-lit expr)
  (cond
    ((number? expr) expr)
    ;; Handle negation: (neg N) -> -N
    ((and (pair? expr) (eq? (car expr) 'neg)
          (number? (cadr expr)))
     (- (cadr expr)))
    (else #f)))


;; ===================================================================
;; 2. Variable type table for procedures
;; ===================================================================

;; During procedure compilation, we track the CHP-3 type of each
;; variable (locals from var-decl and formals).  This is separate
;; from *cast3c-var-types* (which tracks record types for field access).
;;
;; Each entry: (var-name . chp3-type-sexp)
(define *cast3c-proc-var-types* '())

(define (cast3c-reset-proc-var-types!)
  (set! *cast3c-proc-var-types* '()))

(define (cast3c-register-proc-var-type! var-name type-sexp)
  (set! *cast3c-proc-var-types*
        (cons (cons var-name type-sexp)
              (filter (lambda (e) (not (equal? (car e) var-name)))
                      *cast3c-proc-var-types*))))

(define (cast3c-lookup-proc-var-type var-name)
  (let ((entry (assoc var-name *cast3c-proc-var-types*)))
    (if entry (cdr entry) #f)))


;; ===================================================================
;; 3. M3 range-check emission
;; ===================================================================

;; Emit a range-check IF statement for a variable with a checked type.
;; var-name: string, the M3 variable name
;; lo: integer, lower bound
;; hi: integer, upper bound
;; indent: indentation level
;; Returns: M3 text string for the range check
(define (cast3c-emit-range-check var-name lo hi indent)
  (let ((pad (make-string (* indent 2) #\space)))
    (if (not hi)
        ;; Unbounded nat: only check lower bound (non-negative)
        (string-append
         pad "IF " var-name " < " (number->string lo) " THEN"
         (string #\newline)
         pad "  Process.Die(\"Range error: " var-name " = \" & Fmt.Int("
         var-name ") & \" is negative (nat requires >= "
         (number->string lo) ")\");"
         (string #\newline)
         pad "END;")
        ;; Bounded: check both bounds
        (string-append
         pad "IF " var-name " < " (number->string lo)
         " OR " var-name " > " (number->string hi) " THEN"
         (string #\newline)
         pad "  Process.Die(\"Range error: " var-name " = \" & Fmt.Int("
         var-name ") & \" not in "
         (number->string lo) ".." (number->string hi) "\");"
         (string #\newline)
         pad "END;"))))

;; Check if a variable assignment needs a range check.
;; lhs-sexp: the LHS expression S-expression (e.g., (ident "x"))
;; Returns: range-check M3 text or #f if no check needed.
(define (cast3c-maybe-range-check lhs-sexp indent)
  (if (and (pair? lhs-sexp) (eq? (car lhs-sexp) 'id))
      (let* ((var-name (let ((n (cadr lhs-sexp)))
                         (symbol->string n)))
             (ty (cast3c-lookup-proc-var-type var-name)))
        (if (and ty (cast3c-checked-type? ty))
            (let ((range (cast3c-type-range ty)))
              (if range
                  (cast3c-emit-range-check var-name
                                           (car range) (cadr range)
                                           indent)
                  #f))
            #f))
      #f))


(display "cast3c-rangecheck.scm loaded.")
(newline)
