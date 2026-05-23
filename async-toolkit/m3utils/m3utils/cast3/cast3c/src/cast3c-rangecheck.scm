;; cast3c-rangecheck.scm — Range-check insertion for checked types
;;
;; Phase B3: CHP-3 integer types map to (integer ...) with two categories:
;;   - Unchecked: empty ranges — wrapping, no checks
;;   - Checked:   explicit (lo hi) ranges — must stay in range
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
;; Also handles cspc-format (integer #f signed? width (lo hi)) with ranges.
;; Any (integer ...) type with non-empty ranges is checked.  For bits[W]
;; the range is (0 2^W-1) which spans the full width — the range check is
;; redundant but harmless (never triggers since masking keeps values in range).
(define (cast3c-checked-type? ty)
  (and (pair? ty)
       (or ;; cspc format with explicit ranges: (integer _ _ _ (lo hi))
           (and (eq? (car ty) 'integer)
                (>= (length ty) 5)
                (pair? (car (cddddr ty))))
           ;; Unbounded nat: (integer #f #f () ()) — non-negative check
           (and (eq? (car ty) 'integer)
                (>= (length ty) 5)
                (not (caddr ty))       ;; unsigned
                (null? (cadddr ty))    ;; no width
                (null? (car (cddddr ty)))))))

;; Returns #t for unchecked types: integer types with no range constraints.
;; These use wrapping arithmetic (mask to width), no runtime checks.
(define (cast3c-unchecked-type? ty)
  (and (pair? ty)
       (eq? (car ty) 'integer)
       (>= (length ty) 5)
       (null? (car (cddddr ty)))))

;; Returns (lo hi) for a checked type, or #f for unchecked types.
;; lo and hi are Scheme integers (extracted from int-lit wrappers).
;; Handles both bare (lo hi) and cspc-format (range lo hi) intervals.
(define (cast3c-type-range ty)
  (cond
    ((not (pair? ty)) #f)

    ;; cspc format with explicit ranges: (integer _ _ _ (range lo hi)) or (integer _ _ _ (lo hi))
    ((and (eq? (car ty) 'integer)
          (>= (length ty) 5)
          (pair? (car (cddddr ty))))
     (let* ((ranges (car (cddddr ty)))
            ;; Handle both (range lo hi) and bare (lo hi) formats
            (lo-raw (if (eq? (car ranges) 'range) (cadr ranges) (car ranges)))
            (hi-raw (if (eq? (car ranges) 'range) (caddr ranges) (cadr ranges)))
            (lo (cast3c-unwrap-int-lit lo-raw))
            (hi (cast3c-unwrap-int-lit hi-raw)))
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
    ;; Handle negation: (neg N) or (- N) -> -N
    ((and (pair? expr) (memq (car expr) '(neg -))
          (pair? (cdr expr)) (number? (cadr expr))
          (null? (cddr expr)))
     (- (cadr expr)))
    (else #f)))


;; ===================================================================
;; 2. Variable type lookup (via side table)
;; ===================================================================

;; Side table mapping variable names (symbols) to their checked types.
;; Populated during the lowering pass, read during codegen.
;; Reset per-process compilation.
(define *cast3c-range-types* '())

(define (cast3c-range-types-reset!)
  (set! *cast3c-range-types* '()))

(define (cast3c-range-types-register! name-sym ty)
  (set! *cast3c-range-types* (cons (cons name-sym ty) *cast3c-range-types*)))

;; Look up the CHP-3 range type of a variable from the side table.
(define (cast3c-lookup-proc-var-type var-name)
  (let* ((sym (if (string? var-name) (string->symbol var-name) var-name))
         (entry (assq sym *cast3c-range-types*)))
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
  (cond
   ;; Simple variable: (id name)
   ((id? lhs-sexp)
    (let* ((var-name (symbol->string (id-name lhs-sexp)))
           (ty (cast3c-lookup-proc-var-type var-name)))
      (if (and ty (cast3c-checked-type? ty))
          (let ((range (cast3c-type-range ty)))
            (if range
                (cast3c-emit-range-check var-name
                                         (car range) (cadr range)
                                         indent)
                #f))
          #f)))
   ;; Record field: (member-access base field)
   ;; Look up the base variable's type, find the field type.
   ((member-access? lhs-sexp)
    (let* ((base (member-access-base lhs-sexp))
           (field (member-access-field lhs-sexp))
           (base-name (if (id? base) (symbol->string (id-name base)) #f))
           (base-ty (if base-name (cast3c-lookup-proc-var-type base-name) #f))
           ;; For record fields, the field type is determined by the
           ;; record's struct layout in cspc. We don't have that here,
           ;; so we check if the compiled LHS name maps to a checked type.
           ;; The field name forms "base.field" in M3.
           (field-str (if (symbol? field) (symbol->string field)
                          (if (string? field) field #f)))
           (lhs-name (if (and base-name field-str)
                         (string-append base-name "." field-str) #f))
           ;; Check if the field has a registered type
           (field-ty (if field-str
                        (cast3c-lookup-proc-var-type field-str) #f)))
      (if (and field-ty (cast3c-checked-type? field-ty))
          (let ((range (cast3c-type-range field-ty)))
            (if (and range lhs-name)
                (cast3c-emit-range-check lhs-name
                                         (car range) (cadr range)
                                         indent)
                #f))
          #f)))
   (else #f)))


(display "cast3c-rangecheck.scm loaded.")
(newline)
