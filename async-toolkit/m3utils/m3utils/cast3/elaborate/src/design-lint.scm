;; design-lint.scm — Semantic style checker for CHP-3 designs
;;
;; Runs on the parsed S-expression (from cast3fe) and flags violations
;; of the CHP-3 Style Guide (doc/chp-style-guide.tex).
;;
;; Entry point: (design-lint sexp)
;;   sexp    — parsed S-expression (cast3-file ...) from the parser
;;   Returns a list of (severity context message) triples.
;;
;; This operates on PARSED output, not the elaborated flat-design,
;; because the parser output retains the interface/module structure
;; needed to distinguish types-interfaces from implementation modules.
;;
;; April 14, 2026 — Agent D

;; ===================================================================
;; 1. Violation collection
;; ===================================================================

(define *lint-violations* '())

(define (lint-reset!)
  (set! *lint-violations* '()))

(define (lint-warn! context msg)
  (set! *lint-violations*
        (cons (list 'warning context msg) *lint-violations*)))

(define (lint-error! context msg)
  (set! *lint-violations*
        (cons (list 'error context msg) *lint-violations*)))

;; ===================================================================
;; 2. Helper: walk S-expressions
;; ===================================================================

;; Walk all sub-expressions of an S-expression, calling visitor on each.
;; Visitor receives (node context), returns nothing.
(define (walk-sexp sexp visitor context)
  (if (pair? sexp)
      (begin
        (visitor sexp context)
        (for-each (lambda (child)
                    (if (pair? child)
                        (walk-sexp child visitor context)))
                  (cdr sexp)))))

;; Collect all nodes with a given tag from an S-expression
(define (collect-nodes sexp tag)
  (define result '())
  (define (visitor node ctx)
    (if (and (pair? node) (eq? (car node) tag))
        (set! result (cons node result))))
  (walk-sexp sexp visitor "")
  (reverse result))

;; ===================================================================
;; 3. Gather context from the parsed file
;; ===================================================================

;; Determine if this file is a types-only interface (no process type, no module)
(define (types-interface? sexp)
  ;; A types interface has interface declarations but no module body
  ;; and no process-type in its type definitions.
  (define has-module #f)
  (define has-process-type #f)
  (walk-sexp sexp
             (lambda (node ctx)
               (cond ((and (pair? node) (eq? (car node) 'module))
                      (set! has-module #t))
                     ((and (pair? node) (eq? (car node) 'process-type))
                      (set! has-process-type #t))))
             "")
  (and (not has-module) (not has-process-type)))

;; Get the interface name(s)
(define (get-interface-names sexp)
  (define names '())
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (or (eq? (car node) 'interface)
                            (eq? (car node) 'generic-interface))
                        (> (length node) 1)
                        (string? (cadr node)))
                   (set! names (cons (cadr node) names))))
             "")
  (reverse names))

;; Collect all const definitions: returns alist of (name . value)
(define (collect-consts sexp)
  (define consts '())
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (eq? (car node) 'const-def)
                        (> (length node) 2)
                        (string? (cadr node)))
                   (set! consts (cons (cons (cadr node) (caddr node)) consts))))
             "")
  (reverse consts))

;; Collect all type definitions: returns alist of (name . type-expr)
(define (collect-type-defs sexp)
  (define types '())
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (eq? (car node) 'type-def)
                        (> (length node) 2)
                        (string? (cadr node)))
                   (set! types (cons (cons (cadr node) (caddr node)) types))))
             "")
  (reverse types))

;; Collect enum type definitions: returns alist of (name . (val1 val2 ...))
(define (collect-enum-types sexp)
  (define enums '())
  (for-each (lambda (td)
              (let ((name (car td))
                    (texp (cdr td)))
                (if (and (pair? texp) (eq? (car texp) 'enum-type))
                    (set! enums (cons (cons name (cdr texp)) enums)))))
            (collect-type-defs sexp))
  (reverse enums))

;; Collect represents declarations: (concrete-type abstract-type ...)
(define (collect-represents sexp)
  (define reps '())
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (eq? (car node) 'represents-decl)
                        (> (length node) 2))
                   (set! reps (cons node reps))))
             "")
  ;; Also check for represents-type in type-defs
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (eq? (car node) 'type-def)
                        (> (length node) 2)
                        (pair? (caddr node))
                        (eq? (car (caddr node)) 'represents-type))
                   (set! reps (cons (list 'represents-decl
                                          (cadr node)
                                          (caddr node))
                                    reps))))
             "")
  (reverse reps))

;; Build bits[N] → named-type mapping from type definitions
;; e.g., (type-def "word" (bits-type (int-lit 32))) → ("32" . "word")
(define (build-bits-to-name-map sexp)
  (define mapping '())
  (for-each (lambda (td)
              (let ((name (car td))
                    (texp (cdr td)))
                (cond
                 ;; bits-type with int-lit width
                 ((and (pair? texp) (eq? (car texp) 'bits-type)
                       (> (length texp) 1)
                       (pair? (cadr texp)) (eq? (car (cadr texp)) 'int-lit))
                  (let ((width (cadr (cadr texp))))
                    (set! mapping (cons (cons width name) mapping))))
                 ;; nat-sugar-type with int-lit width
                 ((and (pair? texp) (eq? (car texp) 'nat-sugar-type)
                       (> (length texp) 1)
                       (pair? (cadr texp)) (eq? (car (cadr texp)) 'int-lit))
                  (let ((width (cadr (cadr texp))))
                    (set! mapping (cons (cons width name) mapping)))))))
            (collect-type-defs sexp))
  mapping)

;; Collect all procedure and task definitions
(define (collect-proc-defs sexp)
  (define procs '())
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (or (eq? (car node) 'func-def)
                            (eq? (car node) 'chp-proc-def)
                            (eq? (car node) 'chp-task-def))
                        (> (length node) 1)
                        (string? (cadr node)))
                   (set! procs (cons node procs))))
             "")
  (reverse procs))

;; Collect variable declarations with their types inside a CHP body
(define (collect-var-types sexp)
  (define vars '())
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (or (eq? (car node) 'var-decl)
                            (eq? (car node) 'var-decl-init))
                        (> (length node) 2)
                        (string? (cadr node)))
                   (set! vars (cons (cons (cadr node) (caddr node)) vars))))
             "")
  (reverse vars))

;; ===================================================================
;; 4. Check 1: No numeric literals outside types interfaces
;; ===================================================================

(define (check-numeric-literals sexp context is-types-file)
  (if is-types-file
      '() ;; types files are exempt
      (begin
        ;; Walk all expressions, flag int-lit except 0 and 1
        (walk-sexp sexp
                   (lambda (node ctx)
                     ;; Skip const-def bodies (constants are OK)
                     ;; Skip represents-decl bodies
                     ;; The context tells us if we're inside one
                     (if (and (pair? node)
                              (eq? (car node) 'int-lit)
                              (> (length node) 1)
                              (number? (cadr node))
                              (not (= (cadr node) 0))
                              (not (= (cadr node) 1)))
                         (lint-warn! ctx
                                     (string-append "numeric literal "
                                                    (number->string (cadr node))
                                                    " -- should be a named constant"))))
                   context))))

;; Walk but skip const-def and represents bodies
(define (check-numeric-in-process proc-sexp context)
  (define proc-name context)
  ;; Find chp body inside process
  (walk-sexp proc-sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (eq? (car node) 'int-lit)
                        (> (length node) 1)
                        (number? (cadr node))
                        (not (= (cadr node) 0))
                        (not (= (cadr node) 1)))
                   (lint-warn! (string-append "process " proc-name)
                               (string-append "numeric literal "
                                              (number->string (cadr node))
                                              " -- should be a named constant"))))
             context))

;; ===================================================================
;; 5. Check 7: Raw bits[N] where named type exists
;; ===================================================================

(define (check-raw-bits sexp bits-map context is-types-file)
  (if is-types-file
      '() ;; types files define the names, they're exempt
      (walk-sexp sexp
                 (lambda (node ctx)
                   (if (and (pair? node)
                            (or (eq? (car node) 'bits-type)
                                (eq? (car node) 'nat-sugar-type))
                            (> (length node) 1)
                            (pair? (cadr node))
                            (eq? (car (cadr node)) 'int-lit)
                            (> (length (cadr node)) 1))
                       (let* ((width (cadr (cadr node)))
                              (named (assoc width bits-map)))
                         (if named
                             (lint-warn! ctx
                                         (string-append
                                          (if (eq? (car node) 'bits-type) "bits[" "nat[")
                                          (number->string width)
                                          "] -- use '"
                                          (cdr named) "'"))))))
                 context)))

;; ===================================================================
;; 6. Check 8: Procedure parameter count
;; ===================================================================

(define (check-param-count sexp context)
  (for-each
   (lambda (proc)
     (let* ((kind (car proc))
            (name (cadr proc))
            ;; Find formals node
            (formals-node (collect-nodes proc 'formals)))
       (if (and (pair? formals-node)
                (pair? (car formals-node)))
           (let ((nparams (length (cdr (car formals-node)))))
             (if (> nparams 6)
                 (lint-warn! (string-append (symbol->string kind) " " name)
                             (string-append "has "
                                            (number->string nparams)
                                            " parameters (max 6)"
                                            " -- consider decomposing")))))))
   (collect-proc-defs sexp)))

;; ===================================================================
;; 7. Check 4: Parameter direction usage
;; ===================================================================

;; Collect all identifiers read in an expression
(define (collect-reads expr)
  (define reads '())
  (walk-sexp expr
             (lambda (node ctx)
               (if (and (pair? node)
                        (eq? (car node) 'ident)
                        (> (length node) 1)
                        (string? (cadr node)))
                   (set! reads (cons (cadr node) reads))))
             "")
  reads)

;; Collect all identifiers written (LHS of assign)
(define (collect-writes stmt)
  (define writes '())
  (walk-sexp stmt
             (lambda (node ctx)
               (if (and (pair? node)
                        (eq? (car node) 'assign)
                        (> (length node) 2)
                        (pair? (cadr node))
                        (eq? (car (cadr node)) 'ident)
                        (> (length (cadr node)) 1)
                        (string? (cadr (cadr node))))
                   (set! writes (cons (cadr (cadr node)) writes))))
             "")
  writes)

(define (check-param-directions sexp context)
  (for-each
   (lambda (proc)
     (let* ((name (cadr proc))
            (formals-nodes (collect-nodes proc 'formals))
            (body-rest (if (> (length proc) 3) (cdddr proc) '())))
       (if (and (pair? formals-nodes) (pair? (car formals-nodes)))
           (let* ((formals (cdr (car formals-nodes)))
                  ;; Collect reads and writes in the body
                  (all-reads (if (pair? body-rest)
                                 (apply append (map collect-reads body-rest))
                                 '()))
                  (all-writes (if (pair? body-rest)
                                  (apply append (map collect-writes body-rest))
                                  '())))
             (for-each
              (lambda (formal)
                (if (and (pair? formal)
                         (eq? (car formal) 'formal)
                         (> (length formal) 2)
                         (string? (cadr formal)))
                    (let* ((fname (cadr formal))
                           (dir (caddr formal))
                           (is-read (member fname all-reads))
                           (is-written (member fname all-writes)))
                      (cond
                       ;; READONLY but never read
                       ((and (eq? dir '-) (not is-read))
                        (lint-warn! (string-append "procedure " name)
                                    (string-append "READONLY parameter '"
                                                   fname
                                                   "' is never read -- dead parameter?")))
                       ;; VAR but only read
                       ((and (eq? dir '+-)
                             is-read (not is-written))
                        (lint-warn! (string-append "procedure " name)
                                    (string-append "VAR parameter '" fname
                                                   "' is only read -- should be READONLY (-)")))
                       ;; VAR but only written
                       ((and (eq? dir '+-)
                             (not is-read) is-written)
                        (lint-warn! (string-append "procedure " name)
                                    (string-append "VAR parameter '" fname
                                                   "' is only written -- should be output (+)")))))))
              formals)))))
   (collect-proc-defs sexp)))

;; ===================================================================
;; 8. Check 3: No numeric comparison on enum types
;; ===================================================================

(define (check-enum-comparisons sexp enum-names var-types context)
  ;; Build a set of variable names whose type is an enum
  (define enum-vars '())
  (for-each (lambda (vt)
              (let ((vname (car vt))
                    (vtype (cdr vt)))
                (if (and (pair? vtype)
                         (eq? (car vtype) 'named-type)
                         (> (length vtype) 1)
                         (string? (cadr vtype))
                         (assoc (cadr vtype) enum-names))
                    (set! enum-vars (cons vname enum-vars)))))
            var-types)

  ;; Walk expressions looking for (eq (ident X) (int-lit N))
  ;; or (ne (ident X) (int-lit N)) where X is an enum var
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (or (eq? (car node) 'eq) (eq? (car node) 'ne))
                        (= (length node) 3))
                   (let ((lhs (cadr node))
                         (rhs (caddr node)))
                     ;; Check lhs=ident, rhs=int-lit
                     (if (and (pair? lhs) (eq? (car lhs) 'ident)
                              (> (length lhs) 1) (string? (cadr lhs))
                              (member (cadr lhs) enum-vars)
                              (pair? rhs) (eq? (car rhs) 'int-lit))
                         (lint-warn! ctx
                                     (string-append "comparing enum '"
                                                    (cadr lhs)
                                                    "' to numeric "
                                                    (number->string (cadr rhs))
                                                    " -- use enum value")))
                     ;; Check rhs=ident, lhs=int-lit (reversed)
                     (if (and (pair? rhs) (eq? (car rhs) 'ident)
                              (> (length rhs) 1) (string? (cadr rhs))
                              (member (cadr rhs) enum-vars)
                              (pair? lhs) (eq? (car lhs) 'int-lit))
                         (lint-warn! ctx
                                     (string-append "comparing enum '"
                                                    (cadr rhs)
                                                    "' to numeric "
                                                    (number->string (cadr lhs))
                                                    " -- use enum value"))))))
             context))

;; ===================================================================
;; 9. Check 2: No manual bit extraction on represented types
;; ===================================================================

(define (check-bit-range-on-represented sexp represents-list var-types context)
  ;; Build set of type names that have representations
  (define represented-types '())
  (for-each (lambda (r)
              (if (and (pair? r) (> (length r) 1) (string? (cadr r)))
                  (set! represented-types (cons (cadr r) represented-types))))
            represents-list)

  ;; Build set of variable names whose type has a representation
  (define repr-vars '())
  (for-each (lambda (vt)
              (let ((vname (car vt))
                    (vtype (cdr vt)))
                (if (and (pair? vtype)
                         (eq? (car vtype) 'named-type)
                         (> (length vtype) 1)
                         (string? (cadr vtype))
                         (member (cadr vtype) represented-types))
                    (set! repr-vars (cons (cons vname (cadr vtype)) repr-vars)))))
            var-types)

  ;; Walk looking for (bit-range (ident X) ...) or (rshift (ident X) ...)
  ;; where X is a represented variable
  (walk-sexp sexp
             (lambda (node ctx)
               (if (and (pair? node)
                        (or (eq? (car node) 'bit-range)
                            (eq? (car node) 'rshift))
                        (> (length node) 1)
                        (pair? (cadr node))
                        (eq? (car (cadr node)) 'ident)
                        (> (length (cadr node)) 1)
                        (string? (cadr (cadr node))))
                   (let ((vname (cadr (cadr node))))
                     (let ((entry (assoc vname repr-vars)))
                       (if entry
                           (lint-warn! ctx
                                       (string-append
                                        (if (eq? (car node) 'bit-range)
                                            "bit-range" "shift")
                                        " on '" vname
                                        " : " (cdr entry)
                                        "' -- use unpack via representation")))))))
             context))

;; ===================================================================
;; 10. Check 5: Unused abstractions
;; ===================================================================

(define (check-unused-abstractions sexp context)
  ;; Check for represents-type in type-defs that are never referenced
  ;; via pack/unpack/rep/abstract/decode in the rest of the file
  (let ((type-defs (collect-type-defs sexp)))
    ;; Find type names that have represents-type definitions
    (for-each
     (lambda (td)
       (let ((name (car td))
             (texp (cdr td)))
         (if (and (pair? texp) (eq? (car texp) 'represents-type))
             ;; Check if pack, unpack, rep, abstract, or decode reference this type
             (let ((has-use #f))
               (walk-sexp sexp
                          (lambda (node ctx)
                            (if (and (pair? node)
                                     (or (eq? (car node) 'pack)
                                         (eq? (car node) 'unpack)
                                         (eq? (car node) 'rep)
                                         (eq? (car node) 'abstract)
                                         (eq? (car node) 'decode)))
                                (set! has-use #t)))
                          "")
               (if (not has-use)
                   (lint-warn! context
                               (string-append "type '" name
                                              "' has representation but pack/unpack "
                                              "is never used")))))))
     type-defs))

  ;; Check for enum types that are never used in det-sel or comparisons
  (let ((enums (collect-enum-types sexp)))
    (for-each
     (lambda (e)
       (let* ((name (car e))
              (vals (cdr e))
              (has-use #f))
         ;; Check if any enum value appears as (ident "val") in comparisons
         (for-each
          (lambda (v)
            (walk-sexp sexp
                       (lambda (node ctx)
                         (if (and (pair? node)
                                  (eq? (car node) 'ident)
                                  (> (length node) 1)
                                  (string? (cadr node))
                                  (equal? (cadr node) v))
                             (set! has-use #t)))
                       ""))
          vals)
         ;; Also check for (named-type "name") references in var-decls
         (walk-sexp sexp
                    (lambda (node ctx)
                      (if (and (pair? node)
                               (eq? (car node) 'named-type)
                               (> (length node) 1)
                               (string? (cadr node))
                               (equal? (cadr node) name))
                          (set! has-use #t)))
                    "")
         (if (not has-use)
             (lint-warn! context
                         (string-append "enum type '" name
                                        "' is defined but never used")))))
     enums)))

;; ===================================================================
;; 11. Check 6: Local type redefinitions
;; ===================================================================

(define (check-local-type-redefs sexp imported-types context)
  ;; imported-types: alist of (name . type-expr) from all imported interfaces
  ;; Look for type-def in module body that duplicates an imported type
  (let ((modules (collect-nodes sexp 'module)))
    (for-each
     (lambda (mod)
       (let ((mod-name (if (> (length mod) 1) (cadr mod) "?")))
         (for-each
          (lambda (td)
            (let ((name (car td))
                  (texp (cdr td)))
              (let ((imported (assoc name imported-types)))
                (if imported
                    (lint-warn! (string-append "module " mod-name)
                                (string-append "redefines type '" name
                                               "' -- import it instead"))))))
          ;; Collect type-defs only within this module
          (collect-type-defs mod))))
     modules)))

;; ===================================================================
;; Helpers for static range checks
;; ===================================================================

;; Try to evaluate an expression as a constant integer.  Returns the
;; integer value, or #f if the expression isn't a recognizable
;; literal.  Handles the common forms produced by the parser:
;;   (int-lit N)
;;   (hex-lit N)
;;   (neg <expr>)            -- unary minus
;;   (sub (int-lit 0) <e>)   -- "0 - X" idiom for negative literals
(define (eval-literal-int expr)
  (cond
   ((not (pair? expr)) #f)
   ((eq? (car expr) 'int-lit)
    (if (and (> (length expr) 1) (number? (cadr expr))) (cadr expr) #f))
   ((eq? (car expr) 'hex-lit)
    (if (and (> (length expr) 1) (number? (cadr expr))) (cadr expr) #f))
   ((eq? (car expr) 'neg)
    (let ((v (eval-literal-int (cadr expr))))
      (if v (- v) #f)))
   ((and (eq? (car expr) 'sub)
         (= (length expr) 3)
         (pair? (cadr expr))
         (eq? (car (cadr expr)) 'int-lit)
         (= (cadr (cadr expr)) 0))
    (let ((v (eval-literal-int (caddr expr))))
      (if v (- v) #f)))
   (else #f)))

;; Get the constant width of a bits/sbits/nat-sugar type, or #f if
;; non-constant (e.g., (bits-type (ident "W")) for a generic param).
(define (type-bit-width type-expr)
  (cond
   ((not (pair? type-expr)) #f)
   ((or (eq? (car type-expr) 'bits-type)
        (eq? (car type-expr) 'sbits-type)
        (eq? (car type-expr) 'nat-sugar-type))
    (and (> (length type-expr) 1) (eval-literal-int (cadr type-expr))))
   (else #f)))

;; Get the constant (lo . hi) range of a nat-type/int-type, or #f.
(define (type-range type-expr)
  (cond
   ((not (pair? type-expr)) #f)
   ((or (eq? (car type-expr) 'nat-type)
        (eq? (car type-expr) 'int-type))
    (if (>= (length type-expr) 3)
        (let ((lo (eval-literal-int (cadr type-expr)))
              (hi (eval-literal-int (caddr type-expr))))
          (if (and lo hi) (cons lo hi) #f))
        #f))
   (else #f)))

;; ===================================================================
;; Check 9: bits[0] / sbits[0] / nat[0..0] zero-width warning
;; ===================================================================

;; CHP-3 doesn't define semantics for a zero-bit type and cspc's
;; codegen silently coerces it to width 1.  Per the task brief, this
;; should warn rather than silently succeed.

(define (check-zero-width sexp context)
  (walk-sexp
   sexp
   (lambda (node ctx)
     (cond
      ;; bits[0] / sbits[0] / nat[0]
      ((and (pair? node)
            (or (eq? (car node) 'bits-type)
                (eq? (car node) 'sbits-type)
                (eq? (car node) 'nat-sugar-type))
            (> (length node) 1))
       (let ((w (eval-literal-int (cadr node))))
         (if (and w (= w 0))
             (lint-warn! ctx
                         (string-append
                          (case (car node)
                            ((bits-type) "bits[0]")
                            ((sbits-type) "sbits[0]")
                            ((nat-sugar-type) "nat[0]"))
                          " has zero width -- silently coerced to 1 bit; remove or use a non-zero width")))))
      ;; nat[N..N] / int[N..N]: degenerate (only one value)
      ((and (pair? node)
            (or (eq? (car node) 'nat-type)
                (eq? (car node) 'int-type)))
       (let ((r (type-range node)))
         (if (and r (= (car r) (cdr r)))
             (lint-warn! ctx
                         (string-append
                          (if (eq? (car node) 'nat-type) "nat[" "int[")
                          (number->string (car r)) ".."
                          (number->string (cdr r))
                          "] is a degenerate (single-value) range -- prefer a const")))))))
   context))

;; ===================================================================
;; Check 10: Static signed overflow detection
;; ===================================================================

;; For sbits[N] declarations and assigns, check that any literal RHS
;; fits in the signed range [-2^(N-1), 2^(N-1)-1].  Same for
;; int[lo..hi].  Walks the parsed sexp, tracks variable->type pairs,
;; and flags any (assign (ident X) <literal>) or var-decl-init that
;; would overflow.

(define (signed-min-max width)
  (let ((bound (expt 2 (- width 1))))
    (cons (- bound) (- bound 1))))

(define (check-signed-overflow sexp context)
  ;; Pass 1: build var-name -> type-expr map (vars defined in chp).
  (let ((var-types (collect-var-types sexp)))

    ;; Helper: check if `val` fits in the sbits/int type.  Emits a
    ;; warning to lint-warn! if it doesn't.
    (define (check-fit ctx vname type-expr val)
      (cond
       ;; sbits[N] — skip if width <= 0 (handled by Check 9)
       ((let ((w (and (pair? type-expr)
                      (eq? (car type-expr) 'sbits-type)
                      (type-bit-width type-expr))))
          (if (and w (> w 0))
              (let* ((mm (signed-min-max w))
                     (lo (car mm)) (hi (cdr mm)))
                (if (or (< val lo) (> val hi))
                    (lint-warn! ctx
                                (string-append
                                 "sbits[" (number->string w)
                                 "] " vname " := " (number->string val)
                                 " overflows signed range ["
                                 (number->string lo) ".."
                                 (number->string hi) "]"))))
              #f)))
       ;; int[lo..hi]
       ((let ((r (and (pair? type-expr)
                      (eq? (car type-expr) 'int-type)
                      (type-range type-expr))))
          (if r
              (let ((lo (car r)) (hi (cdr r)))
                (if (or (< val lo) (> val hi))
                    (lint-warn! ctx
                                (string-append
                                 "int[" (number->string lo) ".."
                                 (number->string hi) "] " vname
                                 " := " (number->string val)
                                 " is out of range"))))
              #f)))))

    ;; Pass 2: walk for var-decl-init and assign nodes.
    (walk-sexp
     sexp
     (lambda (node ctx)
       (cond
        ;; var-decl-init: type is part of the node.
        ((and (pair? node)
              (eq? (car node) 'var-decl-init)
              (>= (length node) 4)
              (string? (cadr node)))
         (let ((vname (cadr node))
               (type-expr (caddr node))
               (init (cadddr node)))
           (let ((val (eval-literal-int init)))
             (if val (check-fit ctx vname type-expr val)))))

        ;; assign: look up the var in the type map.
        ((and (pair? node)
              (eq? (car node) 'assign)
              (>= (length node) 3)
              (pair? (cadr node))
              (eq? (car (cadr node)) 'ident)
              (string? (cadr (cadr node))))
         (let* ((vname (cadr (cadr node)))
                (rhs (caddr node))
                (type-pair (assoc vname var-types))
                (val (eval-literal-int rhs)))
           (if (and type-pair val)
               (check-fit ctx vname (cdr type-pair) val))))))
     context)))

;; ===================================================================
;; Check 11: Compile-time nat subrange checks
;; ===================================================================

;; For nat[lo..hi] declarations with constant bounds, check that any
;; literal RHS (in var-decl-init or assign) is within [lo..hi].  This
;; catches static violations the runtime check would also catch, but
;; at elaboration time.

(define (check-nat-subrange sexp context)
  (let ((var-types (collect-var-types sexp)))

    (define (check-fit ctx vname type-expr val)
      (let ((r (and (pair? type-expr)
                    (eq? (car type-expr) 'nat-type)
                    (type-range type-expr))))
        (if r
            (let ((lo (car r)) (hi (cdr r)))
              (if (or (< val lo) (> val hi))
                  (lint-warn! ctx
                              (string-append
                               "nat[" (number->string lo) ".."
                               (number->string hi) "] " vname
                               " := " (number->string val)
                               " is out of subrange")))))))

    (walk-sexp
     sexp
     (lambda (node ctx)
       (cond
        ((and (pair? node)
              (eq? (car node) 'var-decl-init)
              (>= (length node) 4)
              (string? (cadr node)))
         (let ((vname (cadr node))
               (type-expr (caddr node))
               (init (cadddr node)))
           (let ((val (eval-literal-int init)))
             (if val (check-fit ctx vname type-expr val)))))

        ((and (pair? node)
              (eq? (car node) 'assign)
              (>= (length node) 3)
              (pair? (cadr node))
              (eq? (car (cadr node)) 'ident)
              (string? (cadr (cadr node))))
         (let* ((vname (cadr (cadr node)))
                (rhs (caddr node))
                (type-pair (assoc vname var-types))
                (val (eval-literal-int rhs)))
           (if (and type-pair val)
               (check-fit ctx vname (cdr type-pair) val))))))
     context)))

;; ===================================================================
;; Check 12: bits[1] should be bool for boolean flags
;; ===================================================================

;; Heuristic: variable names matching boolean-sounding patterns that
;; are declared bits[1] should be bool.  Warning, not hard error.
(define *bool-name-patterns*
  '("flag" "write" "read" "taken" "pending" "running" "done"
    "valid" "ready" "enable" "active" "busy" "halt" "is_" "has_"
    "stall" "flush" "reset" "empty" "full"))

(define (looks-boolean? name)
  ;; Check if name matches any of the boolean-sounding patterns.
  ;; A name matches if it equals a pattern, ends with _pattern,
  ;; starts with pattern_, or starts with is_/has_.
  (define lname name)
  (define (has-suffix pat)
    (let ((plen (string-length pat))
          (nlen (string-length lname)))
      (and (>= nlen plen)
           (equal? (substring lname (- nlen plen) nlen) pat))))
  (define (has-prefix pat)
    (let ((plen (string-length pat))
          (nlen (string-length lname)))
      (and (>= nlen plen)
           (equal? (substring lname 0 plen) pat))))
  (define (check pats)
    (cond ((null? pats) #f)
          ((equal? lname (car pats)) #t)
          ((has-suffix (string-append "_" (car pats))) #t)
          ((has-prefix (string-append (car pats) "_")) #t)
          ((has-prefix (car pats)) (has-prefix (car pats)))
          (else (check (cdr pats)))))
  (check *bool-name-patterns*))

(define (check-bits1-should-be-bool sexp context)
  (let ((var-types (collect-var-types sexp)))
    (for-each
     (lambda (vt)
       (let ((name (car vt))
             (type-expr (cdr vt)))
         ;; bits[1] check
         (if (and (pair? type-expr)
                  (or (eq? (car type-expr) 'bits-type)
                      (eq? (car type-expr) 'nat-sugar-type))
                  (> (length type-expr) 1)
                  (pair? (cadr type-expr))
                  (eq? (car (cadr type-expr)) 'int-lit)
                  (= (cadr (cadr type-expr)) 1)
                  (looks-boolean? name))
             (lint-warn! context
                         (string-append
                          "bits[1] variable '" name
                          "' has boolean-sounding name — use bool instead")))))
     var-types)))

;; ===================================================================
;; Check 13: Enum values must use enum types, not bare nat/bits
;; ===================================================================

;; If a types interface defines an enum and the process uses a variable
;; carrying values from that set, the variable should use the enum type.
;; Heuristic: look for assigns `(assign (ident V) (ident EnumValue))`
;; where EnumValue is one of the enum's values but V has a non-enum type.

(define (check-enum-value-types sexp enum-types var-types context)
  ;; Build a reverse map: enum-value-name → enum-type-name
  (define val-to-enum '())
  (for-each
   (lambda (et)
     (let ((ename (car et))
           (vals (cdr et)))
       (for-each (lambda (v)
                   (if (string? v)
                       (set! val-to-enum (cons (cons v ename) val-to-enum))))
                 vals)))
   enum-types)

  ;; Walk for (assign (ident V) (ident EnumValue)) patterns
  (walk-sexp
   sexp
   (lambda (node ctx)
     (if (and (pair? node)
              (eq? (car node) 'assign)
              (>= (length node) 3)
              (pair? (cadr node))
              (eq? (car (cadr node)) 'ident)
              (string? (cadr (cadr node)))
              (pair? (caddr node))
              (eq? (car (caddr node)) 'ident)
              (string? (cadr (caddr node))))
         (let* ((vname (cadr (cadr node)))
                (rhs-name (cadr (caddr node)))
                (enum-entry (assoc rhs-name val-to-enum))
                (var-entry (assoc vname var-types)))
           (if (and enum-entry var-entry)
               (let ((vtype (cdr var-entry))
                     (etype-name (cdr enum-entry)))
                 ;; Variable should be the enum type, not bits/nat
                 (if (and (pair? vtype)
                          (or (eq? (car vtype) 'bits-type)
                              (eq? (car vtype) 'nat-sugar-type)
                              (eq? (car vtype) 'nat-type)))
                     (lint-warn! ctx
                                 (string-append
                                  "variable '" vname "' assigned enum value '"
                                  rhs-name "' but declared as "
                                  (symbol->string (car vtype))
                                  " — use '" etype-name "'"))))))))
   context))

;; ===================================================================
;; Check 14: No executable code in interfaces
;; ===================================================================

;; Interfaces should only declare types, constants, procedure/task
;; signatures (forward declarations), and process type signatures.
;; A procedure/task body (func-def with a body, not func-forward)
;; inside an interface is a violation.

(define (check-no-code-in-interface sexp context)
  (let ((interfaces (collect-nodes sexp 'interface)))
    (for-each
     (lambda (intf)
       (let ((iname (if (and (> (length intf) 1) (string? (cadr intf)))
                        (cadr intf) "?")))
         ;; Check for func-def (has body) vs func-forward (signature only)
         (walk-sexp
          intf
          (lambda (node ctx)
            (if (and (pair? node)
                     (or (eq? (car node) 'func-def)
                         (eq? (car node) 'chp-proc-def)
                         (eq? (car node) 'chp-task-def)))
                (let ((pname (if (and (> (length node) 1)
                                      (string? (cadr node)))
                                 (cadr node) "?")))
                  (lint-error! (string-append "interface " iname)
                               (string-append "executable code: procedure '"
                                              pname
                                              "' has a body — move to module")))))
          iname)))
     interfaces)
    ;; Also check generic-interface
    (let ((gintfs (collect-nodes sexp 'generic-interface)))
      (for-each
       (lambda (intf)
         (let ((iname (if (and (> (length intf) 1) (string? (cadr intf)))
                          (cadr intf) "?")))
           (walk-sexp
            intf
            (lambda (node ctx)
              (if (and (pair? node)
                       (or (eq? (car node) 'func-def)
                           (eq? (car node) 'chp-proc-def)
                           (eq? (car node) 'chp-task-def)))
                  (let ((pname (if (and (> (length node) 1)
                                        (string? (cadr node)))
                                   (cadr node) "?")))
                    (lint-error! (string-append "interface " iname)
                                 (string-append "executable code: procedure '"
                                                pname
                                                "' has a body — move to module")))))
            iname)))
       gintfs))))

;; ===================================================================
;; Check 15: Temporaries declared at process scope
;; ===================================================================

;; Variables that are assigned inside a loop body but never need their
;; value across iterations should be declared at point of use (inside
;; the loop).  Heuristic: a var-decl at the top of a seq that contains
;; a loop, where the first use inside the loop is a write (assign LHS
;; or recv LHS), is a candidate for moving inside the loop.
;;
;; We only flag variables in the outermost seq that precede a loop;
;; we don't descend into nested procedures or tasks.

(define (check-temp-at-process-scope sexp context)
  (let ((modules (collect-nodes sexp 'module)))
    (for-each
     (lambda (mod)
       (let ((mod-name (if (> (length mod) 1) (cadr mod) "?")))
         (for-each
          (lambda (reveal)
            (for-each
             (lambda (chp-node)
               (let ((body (if (> (length chp-node) 1) (cadr chp-node) '())))
                 ;; body should be a seq with var-decls then statements
                 (if (and (pair? body) (eq? (car body) 'seq))
                     (let loop ((stmts (cdr body))
                                (outer-vars '())
                                (found-loop #f))
                       (cond
                        ((null? stmts) #f)
                        ;; Collect outer var-decl names
                        ((and (not found-loop)
                              (pair? (car stmts))
                              (or (eq? (car (car stmts)) 'var-decl)
                                  (eq? (car (car stmts)) 'var-decl-init))
                              (string? (cadr (car stmts))))
                         (loop (cdr stmts)
                               (cons (cadr (car stmts)) outer-vars)
                               #f))
                        ;; Found a loop — check if outer vars are
                        ;; only used inside
                        ((and (not found-loop)
                              (pair? (car stmts))
                              (eq? (car (car stmts)) 'loop))
                         (let ((loop-body (car stmts)))
                           ;; For each outer var, check if it's first
                           ;; touched by a write inside the loop
                           (for-each
                            (lambda (vname)
                              ;; Check if var is read before written
                              ;; inside the loop — simple heuristic:
                              ;; just check if var appears in the loop
                              ;; at all as an assign LHS or recv LHS
                              (let ((has-write #f))
                                (walk-sexp
                                 loop-body
                                 (lambda (n c)
                                   (cond
                                    ((and (pair? n)
                                          (eq? (car n) 'assign)
                                          (>= (length n) 3)
                                          (pair? (cadr n))
                                          (eq? (car (cadr n)) 'ident)
                                          (equal? (cadr (cadr n)) vname))
                                     (set! has-write #t))
                                    ((and (pair? n)
                                          (eq? (car n) 'recv)
                                          (>= (length n) 3)
                                          (pair? (caddr n))
                                          (eq? (car (caddr n)) 'ident)
                                          (equal? (cadr (caddr n)) vname))
                                     (set! has-write #t))))
                                 "")
                                (if has-write
                                    (lint-warn!
                                     (string-append "process " mod-name)
                                     (string-append
                                      "variable '" vname
                                      "' declared at process scope but written inside loop"
                                      " — declare at point of use")))))
                            outer-vars))
                         (loop (cdr stmts) outer-vars #t))
                        (else (loop (cdr stmts) outer-vars found-loop)))))))
             (collect-nodes reveal 'chp)))
          (collect-nodes mod 'reveal))))
     modules)))

;; ===================================================================
;; Check 16: Nondeterministic selection where deterministic is provable
;; ===================================================================

;; A `(sel ...)` (`:` separator) should be `(det-sel ...)` (`[]`)
;; when the guards are statically provably disjoint.
;;
;; Heuristic patterns that trigger the warning:
;;
;; 1. Else guard present — if there's an `(else-guard ...)` arm, the
;;    selection is inherently deterministic.
;;
;; 2. All non-else guards are equality tests on the SAME discriminant
;;    against distinct constants:
;;      (guard (eq (ident "x") (int-lit C1)) ...)
;;      (guard (eq (ident "x") (int-lit C2)) ...)
;;    The guards are mutually exclusive by construction.
;;
;; 3. Complementary comparisons on the same discriminant:
;;      (guard (ge (ident "x") (int-lit K)) ...)
;;      (guard (lt (ident "x") (int-lit K)) ...)

;; Helper: extract the discriminant ident from a guard expression if
;; it is a simple equality/comparison test against a constant.
;; Returns (disc-name . test-tag) or #f.
;;   test-tag is one of: (eq . val), (ne . val), (lt . val),
;;   (gt . val), (le . val), (ge . val).
(define (guard-discriminant guard-expr)
  (if (and (pair? guard-expr) (>= (length guard-expr) 3))
      (let ((op (car guard-expr))
            (lhs (cadr guard-expr))
            (rhs (caddr guard-expr)))
        (cond
         ;; (op (ident X) (int-lit N))
         ((and (memq op '(eq ne lt gt le ge))
               (pair? lhs) (eq? (car lhs) 'ident) (string? (cadr lhs))
               (pair? rhs) (eq? (car rhs) 'int-lit) (number? (cadr rhs)))
          (cons (cadr lhs) (cons op (cadr rhs))))
         ;; (op (int-lit N) (ident X))  — reversed
         ((and (memq op '(eq ne lt gt le ge))
               (pair? rhs) (eq? (car rhs) 'ident) (string? (cadr rhs))
               (pair? lhs) (eq? (car lhs) 'int-lit) (number? (cadr lhs)))
          (cons (cadr rhs) (cons op (cadr lhs))))
         (else #f)))
      #f))

;; Check if a list of guard discriminants all share the same
;; discriminant name and are all equality tests against distinct values.
(define (all-eq-on-same-disc discs)
  (if (or (null? discs) (not (pair? (car discs)))) #f
      (let ((disc-name (caar discs)))
        (let loop ((ds discs) (vals '()))
          (cond
           ((null? ds) #t)
           ((not (and (pair? (car ds)) (pair? (cdar ds)))) #f)
           ((not (equal? (caar ds) disc-name)) #f)
           ((not (eq? (car (cdar ds)) 'eq)) #f)
           ((member (cdr (cdar ds)) vals) #f)  ;; duplicate const
           (else (loop (cdr ds) (cons (cdr (cdar ds)) vals))))))))

;; Check for complementary comparison pairs on the same discriminant:
;; (ge X K) + (lt X K), or (gt X K) + (le X K), etc.
(define (has-complementary-pair discs)
  (if (or (< (length discs) 2) (not (pair? (car discs)))) #f
      (let ((disc-name (caar discs)))
        (if (not (let loop ((ds discs))
                   (cond ((null? ds) #t)
                         ((not (pair? (car ds))) #f)
                         ((equal? (caar ds) disc-name) (loop (cdr ds)))
                         (else #f))))
            #f  ;; not all same discriminant
            ;; Collect (op . val) pairs and look for complements.
            (let ((tests (map (lambda (d) (if (pair? d) (cdr d) (cons 'unknown 0))) discs)))
              (let check ((ts tests))
                (cond
                 ((null? ts) #f)
                 ;; ge+lt on same K, gt+le on same K, lt+ge, le+gt
                 ((let ((t (car ts)))
                    (let seek ((rest (cdr ts)))
                      (cond
                       ((null? rest) #f)
                       ((and (equal? (cdr t) (cdr (car rest)))
                             (or (and (eq? (car t) 'ge) (eq? (car (car rest)) 'lt))
                                 (and (eq? (car t) 'lt) (eq? (car (car rest)) 'ge))
                                 (and (eq? (car t) 'gt) (eq? (car (car rest)) 'le))
                                 (and (eq? (car t) 'le) (eq? (car (car rest)) 'gt))))
                        #t)
                       (else (seek (cdr rest))))))
                  #t)
                 (else (check (cdr ts))))))))))

(define (check-nondet-should-be-det sexp context)
  (walk-sexp
   sexp
   (lambda (node ctx)
     (if (and (pair? node) (eq? (car node) 'sel))
         (let* ((arms (cdr node))
                (has-else (let loop ((a arms))
                            (cond ((null? a) #f)
                                  ((and (pair? (car a))
                                        (eq? (car (car a)) 'else-guard))
                                   #t)
                                  (else (loop (cdr a))))))
                (guard-exprs
                 (let loop ((a arms) (acc '()))
                   (cond ((null? a) (reverse acc))
                         ((and (pair? (car a))
                               (eq? (car (car a)) 'guard)
                               (>= (length (car a)) 2))
                          (loop (cdr a) (cons (cadr (car a)) acc)))
                         (else (loop (cdr a) acc)))))
                (discs (let loop ((gs guard-exprs) (acc '()))
                         (cond ((null? gs) (reverse acc))
                               ((guard-discriminant (car gs))
                                => (lambda (d) (loop (cdr gs) (cons d acc))))
                               (else '())))))  ;; unknown guard → bail
           ;; Reason 1: else guard present
           (if has-else
               (lint-warn! ctx
                           "nondeterministic selection (:) has else guard — use deterministic ([])")
               ;; Reason 2: all guards are eq on same discriminant with distinct constants
               (if (and (not (null? discs))
                        (= (length discs) (length guard-exprs))
                        (all-eq-on-same-disc discs))
                   (lint-warn! ctx
                               (string-append
                                "nondeterministic selection (:) on '"
                                (caar discs)
                                "' against distinct constants — use deterministic ([])"))
                   ;; Reason 3: complementary comparison pair
                   (if (and (not (null? discs))
                            (= (length discs) (length guard-exprs))
                            (has-complementary-pair discs))
                       (lint-warn! ctx
                                   (string-append
                                    "nondeterministic selection (:) on '"
                                    (caar discs)
                                    "' with complementary guards — use deterministic ([])"))))))))
   context))

;; ===================================================================
;; 12. Main entry point
;; ===================================================================

(define (design-lint sexp)
  ;; sexp is a (cast3-file ...) parsed S-expression
  (lint-reset!)

  (let* ((is-types (types-interface? sexp))
         (intf-names (get-interface-names sexp))
         (context (if (pair? intf-names) (car intf-names) "unknown"))
         (type-defs (collect-type-defs sexp))
         (enum-types (collect-enum-types sexp))
         (bits-map (build-bits-to-name-map sexp))
         (var-types (collect-var-types sexp))
         (represents (collect-represents sexp))
         (procs (collect-proc-defs sexp)))

    ;; Check 1: numeric literals in process bodies (not types files)
    (if (not is-types)
        (begin
          ;; Walk only process/module bodies, skip const-def and type-def
          (let ((modules (collect-nodes sexp 'module)))
            (for-each
             (lambda (mod)
               (let ((mod-name (if (> (length mod) 1) (cadr mod) "?")))
                 ;; Find reveal nodes (process bodies)
                 (for-each
                  (lambda (reveal)
                    ;; Find chp bodies inside reveal
                    (let ((chp-nodes (collect-nodes reveal 'chp)))
                      (for-each
                       (lambda (chp)
                         (check-numeric-in-process chp mod-name))
                       chp-nodes)))
                  (collect-nodes mod 'reveal))))
             modules))))

    ;; Check 2: bit-range on represented types
    (if (not is-types)
        (check-bit-range-on-represented sexp represents var-types context))

    ;; Check 3: numeric comparison on enum types
    (if (not is-types)
        (check-enum-comparisons sexp enum-types var-types context))

    ;; Check 4: parameter direction usage
    (check-param-directions sexp context)

    ;; Check 5: unused abstractions
    (check-unused-abstractions sexp context)

    ;; Check 6: local type redefinitions
    ;; (need imported types from interface; for single-file, check
    ;;  module body vs interface definitions)
    (let ((intf-types '()))
      ;; Collect types from interfaces
      (for-each
       (lambda (intf)
         (set! intf-types
               (append intf-types (collect-type-defs intf))))
       (collect-nodes sexp 'interface))
      ;; Check module bodies
      (check-local-type-redefs sexp intf-types context))

    ;; Check 7: raw bits[N] where named type exists
    (if (not is-types)
        (check-raw-bits sexp bits-map context is-types))

    ;; Check 8: procedure parameter count
    (check-param-count sexp context)

    ;; Check 9: bits[0] / sbits[0] / nat[0..0] zero-width warning
    (check-zero-width sexp context)

    ;; Check 10: signed overflow at compile time
    (check-signed-overflow sexp context)

    ;; Check 11: nat subrange checks at compile time
    (check-nat-subrange sexp context)

    ;; Check 12: bits[1] should be bool for boolean flags
    (if (not is-types)
        (check-bits1-should-be-bool sexp context))

    ;; Check 13: enum values must use enum types
    (if (not is-types)
        (check-enum-value-types sexp enum-types var-types context))

    ;; Check 14: no executable code in interfaces
    (check-no-code-in-interface sexp context)

    ;; Check 15: temporaries at process scope
    (if (not is-types)
        (check-temp-at-process-scope sexp context))

    ;; Check 16: nondeterministic selection where deterministic is provable
    (if (not is-types)
        (check-nondet-should-be-det sexp context)))

  ;; Return violations in order
  (reverse *lint-violations*))

;; ===================================================================
;; 13. Output formatting
;; ===================================================================

(define (lint-print-violations violations)
  (for-each
   (lambda (v)
     (let ((severity (car v))
           (context (cadr v))
           (msg (caddr v)))
       (display (string-append "LINT "
                               (if (eq? severity 'error) "ERROR" "WARN")
                               ": " context ": " msg))
       (newline)))
   violations)
  (display (string-append "--- "
                           (number->string (length violations))
                           " lint violation"
                           (if (= (length violations) 1) "" "s")
                           " ---"))
  (newline))

;; ===================================================================
;; 14. File-level entry point
;; ===================================================================

(define (lint-file cast3-file parser-cmd)
  ;; Parse the file, run lint, print results
  (let* ((sexp (call-with-input-file
                    (string-append "/tmp/lint-parse-"
                                   (number->string (random 100000))
                                   ".sexp")
                  (lambda (dummy)
                    ;; We need to parse via the external parser
                    ;; For now, read from a pre-parsed file
                    (display (string-append "lint-file: parsing " cast3-file))
                    (newline)
                    '(cast3-file)))))
    ;; Caller should pass parsed sexp directly
    (display "lint-file: use (design-lint sexp) with pre-parsed input")
    (newline)))

;; Convenience: lint a parsed sexp and print results
(define (lint-and-print sexp)
  (let ((violations (design-lint sexp)))
    (lint-print-violations violations)
    violations))

(display "design-lint.scm loaded.")
(newline)
