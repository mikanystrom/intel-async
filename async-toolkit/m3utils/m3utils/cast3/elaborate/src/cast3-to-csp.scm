; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; cast3-to-csp.scm — Translate CAST-3/CHP-3 elaborated S-expressions
;;                     to the old cspc internal format
;;
;; Input:  (flat-design (process "Mod" "T" (ports ...) (chp ...) ...))
;;         as produced by elaborate.scm
;;
;; Output: ("ModName"
;;          (csp () () () () INITS BODY)
;;          (cellinfo "ModName" "ModName" () (PORT-DEFS...)))
;;         as expected by cspc loaddata1! / switch-proc!
;;
;; Usage:
;;   (load "cast3-to-csp.scm")
;;   (define *cell* (cast3-to-csp flat-design-sexp))
;;   ;; then call loaddata1! which reads *cell*
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;


;; ===================================================================
;; Node accessors for structured S-expressions used in this file
;; ===================================================================
;;
;; See coding-practices.tex: use accessors, not bare car/cdr.
;; Port-level accessors (port-name, port-dir, port-type) live in types.scm.

;; --- process: (process MOD-NAME TYPE-NAME PORTS-CLAUSE BLOCKS...) ---
(define (process-mod-name p) (cadr p))
(define (process-ports-clause p) (cadddr p))
(define (process-blocks p) (cddddr p))

;; --- Statement arg access: (TAG ARG1 ARG2) ---
(define (stmt-arg1 s) (cadr s))
(define (stmt-arg2 s) (caddr s))

;; --- var1: (var1 (decl1 (id name) type)) ---
;; Parser now emits var1/decl1 directly; no more var-decl/var-decl-init.

;; --- guard: (guard COND-EXPR BODY...) ---
;; NOTE: guard-expr/guard-body are defined in node-sel.scm and
;; interp.scm for bare-pair guards ((COND BODY...)).  The tagged
;; (guard ...) format accessors use csp- prefix to avoid shadowing.
(define (csp-guard-expr g) (cadr g))
(define (csp-guard-body g) (cddr g))

;; --- elab-loop / elab-par-loop: (TAG IDX RANGE-EXPR BODY...) ---
(define (elab-loop-idx s) (cadr s))
(define (elab-loop-range s) (caddr s))
(define (elab-loop-body s) (cdddr s))

;; --- range: (range LO HI) ---
(define (csp-range-lo r) (cadr r))
(define (csp-range-hi r) (caddr r))

;; --- reduce ops: (TAG IDX RANGE-EXPR BODY) ---
(define (reduce-idx e) (cadr e))
(define (reduce-range e) (caddr e))
(define (reduce-body e) (cadddr e))

;; --- Binary expression: (OP LEFT RIGHT) ---
(define (binop-left e) (cadr e))
(define (binop-right e) (caddr e))

;; --- Unary expression: (OP ARG) ---
(define (unop-arg e) (cadr e))

;; --- id: (id NAME) ---
(define (id-name e) (cadr e))

;; --- qualified: (qualified INTF MEMBER) ---
(define (qualified-intf e) (cadr e))
(define (qualified-member e) (caddr e))

;; --- Literal: (bool-lit VALUE) / (string-lit VALUE) ---
;; Note: int-lit and hex-lit are now bare numbers.
(define (lit-value e) (cadr e))

;; --- apply: (apply CALLEE ARGS...) ---
;; callee is (id name) or a string

;; --- call-qualified: (call-qualified INTF FUNC ARGS...) ---
(define (call-qualified-intf e) (cadr e))
(define (call-qualified-func e) (caddr e))
(define (call-qualified-args e) (cdddr e))

;; --- bit-range: (bit-range EXPR HI LO) ---
(define (bit-range-expr e) (cadr e))
(define (bit-range-hi e) (caddr e))
(define (bit-range-lo e) (cadddr e))

;; --- array-access: (array-access BASE INDEX) ---
;; Named with csp- prefix to avoid colliding with cspc's recursive
;; array-access-base in csp/src/expr.scm.
(define (csp-array-access-base e) (cadr e))
(define (csp-array-access-index e) (caddr e))

;; --- Range types: (nat-type LO HI), (int-type LO HI) ---
(define (range-type-lo ty) (cadr ty))
(define (range-type-hi ty) (caddr ty))

;; --- Unary type constructors: (bits-type W) / (sbits-type W) / (channel-type DATA) etc. ---
(define (unary-type-arg ty) (cadr ty))

;; --- Array type (old format): (array-type LO HI ELEM) ---
(define (array-type-lo ty) (cadr ty))
(define (array-type-hi ty) (caddr ty))
(define (array-type-elem ty) (cadddr ty))


;; ===================================================================
;; Top-level converter
;; ===================================================================

(define (cast3-to-csp flat-sexp)
  ;; flat-sexp is (flat-design (process "Mod" "T" (ports ...) block ...))
  (if (not (and (pair? flat-sexp) (eq? (car flat-sexp) 'flat-design)))
      (error "cast3-to-csp: expected (flat-design ...)"))
  (let* ((proc (cadr flat-sexp))
         (mod-name  (process-mod-name proc))    ;; "Mod"
         (type-name (caddr proc))               ;; "T"
         (ports-clause (process-ports-clause proc))  ;; (ports ...)
         (blocks (process-blocks proc))         ;; remaining blocks: (chp ...) (subcells ...) etc.
         ;; Extract the CHP body
         (chp-block (find-chp-block blocks))
         (chp-body  (if chp-block (cdr chp-block) '()))
         ;; Build the old-format body
         (old-body  (if (null? chp-body)
                        '(sequence)
                        (if (= (length chp-body) 1)
                            (convert-stmt-to-csp (car chp-body))
                            `(sequence ,@(map convert-stmt-to-csp chp-body)))))
         ;; Build port init declarations
         (old-inits (convert-ports-to-inits ports-clause))
         ;; Build cellinfo
         (old-cellinfo (convert-ports-to-cellinfo mod-name ports-clause)))

    ;; Return the *cell* tuple
    (list mod-name
          (list 'csp
                '()         ;; funcs
                '()         ;; structs
                '()         ;; refparents
                '()         ;; declparents
                old-inits   ;; inits
                old-body)   ;; body
          old-cellinfo)))

(define (cddddr x) (cdr (cdddr x)))

(define (find-chp-block blocks)
  (cond
   ((null? blocks) #f)
   ((and (pair? (car blocks)) (eq? (car (car blocks)) 'chp))
    (car blocks))
   (else (find-chp-block (cdr blocks)))))


;; ===================================================================
;; Statement converter: CHP-3 → old cspc format
;; ===================================================================

(define (convert-stmt-to-csp stmt)
  (if (not (pair? stmt)) stmt
      (let ((tag (car stmt)))
        (case tag

          ;; --- Composition ---
          ((sequence)
           `(sequence ,@(map convert-stmt-to-csp (cdr stmt))))

          ((par parallel)
           `(parallel ,@(map convert-stmt-to-csp (cdr stmt))))

          ;; --- Communication ---
          ((send)
           `(send ,(convert-expr-to-csp (send-port stmt))
                  ,(convert-expr-to-csp (send-val stmt))))

          ((recv)
           `(recv ,(convert-expr-to-csp (recv-port stmt))
                  ,(convert-expr-to-csp (recv-var stmt))))

          ;; --- Assignment ---
          ((assign)
           `(assign ,(convert-expr-to-csp (assign-lhs stmt))
                    ,(convert-expr-to-csp (assign-rhs stmt))))

          ;; --- Variable declarations (new format: var1/decl1) ---
          ((var1)
           ;; Already in new format, pass through
           stmt)

          ;; --- Selection ---
          ((nondet-if)
           ;; Convert guard children: bare pair (EXPR BODY...) or (else BODY)
           (let ((guards (cdr stmt)))
             `(nondet-if
               ,@(map (lambda (gc)
                        (cond
                          ((and (pair? gc) (eq? (car gc) 'else))
                           gc)
                          ((pair? gc)
                           (let* ((cond-expr (convert-expr-to-csp (car gc)))
                                  (body-stmts (cdr gc))
                                  (body (if (= (length body-stmts) 1)
                                            (convert-stmt-to-csp (car body-stmts))
                                            `(sequence
                                               ,@(map convert-stmt-to-csp
                                                      body-stmts)))))
                             (list cond-expr body)))
                          (else gc)))
                      guards))))

          ((if)
           ;; Deterministic selection — convert to if
           (let ((guards (cdr stmt)))
             `(if
               ,@(map (lambda (gc)
                        (cond
                          ((and (pair? gc) (eq? (car gc) 'else))
                           gc)
                          ((pair? gc)
                           (let* ((cond-expr (convert-expr-to-csp (car gc)))
                                  (body-stmts (cdr gc))
                                  (body (if (= (length body-stmts) 1)
                                            (convert-stmt-to-csp (car body-stmts))
                                            `(sequence
                                               ,@(map convert-stmt-to-csp
                                                      body-stmts)))))
                             (list cond-expr body)))
                          (else gc)))
                      guards))))

          ;; --- Loop ---
          ((loop)
           ;; (loop stmt ...) — check if body is a nondet-if (→ do pattern)
           (let ((body (cdr stmt)))
             (if (and (= (length body) 1)
                      (pair? (car body))
                      (memq (car (car body)) '(nondet-if if)))
                 ;; loop wrapping selection → cspc "do" pattern
                 (let ((sel-body (convert-stmt-to-csp (car body))))
                   ;; sel-body is (nondet-if ...) or (if ...) → extract guard pairs
                   (if (and (pair? sel-body)
                            (memq (car sel-body) '(nondet-if if)))
                       `(do ,@(cdr sel-body))
                       ;; fallback: wrap in do with always-true guard
                       `(do (#t ,sel-body)))))
                 ;; plain loop → do with always-true guard
                 `(do (#t ,(if (= (length body) 1)
                               (convert-stmt-to-csp (car body))
                               `(sequence
                                  ,@(map convert-stmt-to-csp body))))))))

          ;; --- Skip ---
          ((skip) '(sequence))

          ;; --- Ghost variables: strip for compilation ---
          ((ghost-var-decl ghost-var-decl-init)
           '(sequence))   ;; discard ghost state

          ((ghost-assign)
           '(sequence))   ;; discard ghost updates

          ;; --- Assert: convert to eval of assertion check ---
          ((assert)
           `(eval ,(convert-expr-to-csp (assert-expr stmt))))

          ;; --- Print ---
          ((print)
           `(eval (apply (id print) ,(convert-expr-to-csp (print-expr stmt)))))

          ;; --- Elab loops ---
          ((elab-loop)
           ;; (elab-loop "i" (range lo hi) stmt ...)
           (let* ((idx (string->symbol (elab-loop-idx stmt)))
                  (range-expr (elab-loop-range stmt))
                  (body-stmts (elab-loop-body stmt))
                  (lo (convert-expr-to-csp (csp-range-lo range-expr)))
                  (hi (convert-expr-to-csp (csp-range-hi range-expr)))
                  (body (if (= (length body-stmts) 1)
                            (convert-stmt-to-csp (car body-stmts))
                            `(sequence
                               ,@(map convert-stmt-to-csp body-stmts)))))
             `(sequential-loop ,idx (range ,lo ,hi) ,body)))

          ((elab-par-loop)
           (let* ((idx (string->symbol (elab-loop-idx stmt)))
                  (range-expr (elab-loop-range stmt))
                  (body-stmts (elab-loop-body stmt))
                  (lo (convert-expr-to-csp (csp-range-lo range-expr)))
                  (hi (convert-expr-to-csp (csp-range-hi range-expr)))
                  (body (if (= (length body-stmts) 1)
                            (convert-stmt-to-csp (car body-stmts))
                            `(sequence
                               ,@(map convert-stmt-to-csp body-stmts)))))
             `(parallel-loop ,idx (range ,lo ,hi) ,body)))

          ;; --- Fallthrough: pass unknown nodes ---
          (else stmt))))


;; ===================================================================
;; Expression converter: CHP-3 → old cspc format
;; ===================================================================

(define (convert-expr-to-csp expr)
  (cond
   ((not (pair? expr)) expr)
   (else
    (let ((tag (car expr)))
      (case tag

        ;; --- Identifier ---
        ((id)
         ;; Already in new format — ensure symbol
         (let ((n (id-name expr)))
           (if (symbol? n) expr
               `(id ,(string->symbol n)))))

        ;; --- Qualified name ---
        ((qualified)
         ;; (qualified "Intf" "name") → (id Intf.name)
         `(id ,(string->symbol
                (string-append (qualified-intf expr) "." (qualified-member expr)))))

        ;; --- Literals ---
        ;; Note: int-lit and hex-lit are now bare numbers, handled
        ;; by the (not (pair? expr)) check above.
        ((bool-lit)
         (let ((v (lit-value expr)))
           (cond ((eq? v 'true)  #t)
                 ((eq? v 'false) #f)
                 ((eq? v #t) #t)
                 ((eq? v #f) #f)
                 (else v))))
        ((string-lit) (lit-value expr))

        ;; --- Binary operators: rename ---
        ((add) `(+  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((sub) `(-  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((mul) `(*  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((div) `(/  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((mod) `(%  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((exp) `(** ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))

        ((eq)  `(== ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((ne)  `(!= ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((lt)  `(<  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((gt)  `(>  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((le)  `(<= ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((ge)  `(>= ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))

        ((and) `(&  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((or)  `(|  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((xor) `(^  ,(convert-expr-to-csp (binop-left expr))
                    ,(convert-expr-to-csp (binop-right expr))))
        ((lshift) `(<< ,(convert-expr-to-csp (binop-left expr))
                       ,(convert-expr-to-csp (binop-right expr))))
        ((rshift) `(>> ,(convert-expr-to-csp (binop-left expr))
                       ,(convert-expr-to-csp (binop-right expr))))

        ;; --- Unary operators ---
        ((neg) `(- ,(convert-expr-to-csp (unop-arg expr))))
        ((not) `(not ,(convert-expr-to-csp (unop-arg expr))))
        ((pos) (convert-expr-to-csp (unop-arg expr)))

        ;; --- Probe ---
        ((probe) `(probe ,(convert-expr-to-csp (unop-arg expr))))

        ;; --- Access ---
        ((array-access)
         `(array-access ,(convert-expr-to-csp (csp-array-access-base expr))
                        ,(convert-expr-to-csp (csp-array-access-index expr))))

        ((bit-range)
         ;; (bit-range expr hi lo) → (bits expr lo hi)
         `(bits ,(convert-expr-to-csp (bit-range-expr expr))
                ,(convert-expr-to-csp (bit-range-lo expr))
                ,(convert-expr-to-csp (bit-range-hi expr))))

        ;; --- Function calls ---
        ((call-qualified)
         ;; (call-qualified "Intf" "func" arg ...)
         ;;   → (apply (id Intf.func) arg ...)
         `(apply (id ,(string->symbol
                       (string-append (call-qualified-module expr) "." (call-qualified-proc expr))))
                 ,@(map convert-expr-to-csp (call-qualified-args expr))))

        ;; --- Reduce loops ---
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         (let* ((idx (string->symbol (reduce-idx expr)))
                (range-expr (reduce-range expr))
                (body (convert-expr-to-csp (reduce-body expr)))
                (lo (convert-expr-to-csp (csp-range-lo range-expr)))
                (hi (convert-expr-to-csp (csp-range-hi range-expr)))
                (op (case tag
                      ((reduce-add) '+)
                      ((reduce-mul) '*)
                      ((reduce-and) '&)
                      ((reduce-or)  '|)
                      ((reduce-xor) '^))))
           `(loop-expression ,idx (range ,lo ,hi) ,op ,body)))

        ;; --- Fallthrough ---
        (else (map convert-expr-to-csp expr)))))))


;; ===================================================================
;; Type converter: CHP-3 → old cspc format
;; ===================================================================

;; Resolve a type name from various formats.
;; Returns a string name or #f.
(define (csp-resolve-type-name ty-expr)
  (cond
    ((string? ty-expr) (string->symbol ty-expr))
    ((symbol? ty-expr) ty-expr)
    ((not (pair? ty-expr)) #f)
    ((named-type? ty-expr) (named-type-name ty-expr))
    ((id? ty-expr) (id-name ty-expr))
    (else #f)))

;; Evaluate a constant expression from a type range.
;; Handles: bare numbers, (- N) for negation, (+ A B) etc.
;; Returns a Scheme number or the original expression if not evaluable.
(define (csp-eval-const-expr e)
  (cond ((number? e) e)
        ((and (pair? e) (eq? (car e) '-) (null? (cddr e))
              (number? (cadr e)))
         (- (cadr e)))
        ((and (pair? e) (eq? (car e) '+) (= (length e) 3))
         (let ((a (csp-eval-const-expr (cadr e)))
               (b (csp-eval-const-expr (caddr e))))
           (if (and (number? a) (number? b)) (+ a b) e)))
        ((and (pair? e) (eq? (car e) '-) (= (length e) 3))
         (let ((a (csp-eval-const-expr (cadr e)))
               (b (csp-eval-const-expr (caddr e))))
           (if (and (number? a) (number? b)) (- a b) e)))
        (else e)))

;; Convert a CHP-3 / CAST-3 type expression to cspc's internal format.
;; Handles all type formats from the parser and elaborator.
;; Uses the symtab for named type resolution.
(define (convert-type-to-csp ty)
  (if (not (pair? ty)) ty
      (let ((tag (car ty)))
        (case tag
          ;; nat[N]: (nat-sugar-type N) → (integer #f #f N ())
          ((nat-sugar-type)
           (let ((w (if (number? (cadr ty)) (cadr ty) '())))
             (make-integer #f #f w '())))

          ;; int[N]: (int-sugar-type N) → (integer #f #t N ())
          ((int-sugar-type)
           (let ((w (if (number? (cadr ty)) (cadr ty) '())))
             (make-integer #f #t w '())))

          ;; nat[lo..hi]: (nat-type lo hi) — checked type, preserve ranges
          ((nat-type)
           (let* ((lo (range-type-lo ty))
                  (hi (range-type-hi ty))
                  (width (if (and (number? lo) (number? hi))
                             (bits-needed-unsigned hi)
                             '()))
                  (ranges (if (and (number? lo) (number? hi))
                              (list 'range lo hi) '())))
             (make-integer #f #f width ranges)))

          ;; int[lo..hi]: (int-type lo hi) — checked type, preserve ranges
          ((int-type)
           (let* ((lo (range-type-lo ty))
                  (hi (range-type-hi ty))
                  (width (if (and (number? lo) (number? hi))
                             (bits-needed-signed lo hi)
                             '()))
                  (ranges (if (and (number? lo) (number? hi))
                              (list 'range lo hi) '())))
             (make-integer #f #t width ranges)))

          ;; bits[W]: (bits-type W) → (integer #f #f W (range 0 2^W-1))
          ((bits-type)
           (let ((w (unary-type-arg ty)))
             (if (number? w)
                 (make-integer #f #f w (list 'range 0 (- (expt 2 w) 1)))
                 (make-integer #f #f w '()))))

          ;; sbits[W]: (sbits-type W) → (integer #f #t W (range lo hi))
          ((sbits-type)
           (let ((w (unary-type-arg ty)))
             (if (number? w)
                 (make-integer #f #t w (list 'range
                                             (- (expt 2 (- w 1)))
                                             (- (expt 2 (- w 1)) 1)))
                 (make-integer #f #t w '()))))

          ;; bool-type → (boolean #f)
          ((boolean) '(boolean #f))

          ;; Unbounded nat/int
          ((nat-unbounded) (make-integer #f #f '() '()))
          ((int-unbounded) (make-integer #f #t '() '()))

          ;; shared-type: unwrap to inner type
          ((shared-type) (convert-type-to-csp (cadr ty)))

          ;; (id sym) as type reference → treat as named-type
          ((id)
           (let ((n (id-name ty)))
             (convert-type-to-csp
              (make-named-type (if (string? n) (string->symbol n) n)))))

          ;; Named type: look up in symtab
          ((named-type)
           (let* ((raw-name (named-type-name ty))
                  (name (if (string? raw-name) (string->symbol raw-name) raw-name)))
             (cond
              ;; Record type — use mangled name for scope-unique M3 modules
              ((symtab-record-fields name 0)
               (let ((mn (symtab-record-mangled-name name 0)))
                 (list 'structure #f (if mn (string->symbol mn) name))))
              ;; Type-def that resolves to array or other compound type
              ((let ((st (symtab-source-type name 0)))
                 (and st (pair? st)
                      (eq? (car st) 'array-type)
                      st))
               => convert-type-to-csp)
              ;; Type alias: resolve source type and convert recursively
              ((symtab-source-type name 0)
               => (lambda (st) (convert-type-to-csp st)))
              ;; Fallback: width from symtab
              ((symtab-type-width name 0)
               => (lambda (w)
                    (make-integer #f #f w '())))
              (else (make-integer #f #f '() '())))))

          ;; Qualified type: resolve by unqualified name
          ((qualified-type)
           (let ((name (let ((n (qualified-type-name ty)))
                         (if (string? n) (string->symbol n) n))))
             (cond
              ((symtab-record-fields name 0)
               (let ((mn (symtab-record-mangled-name name 0)))
                 (list 'structure #f (if mn (string->symbol mn) name))))
              ((symtab-type-width name 0)
               => (lambda (w)
                    (make-integer #f #f w '())))
              (else (make-integer #f #f '() '())))))

          ;; Instantiated/inst types (should be resolved by elaborator)
          ((instantiated-type inst-type) (make-integer #f #f '() '()))

          ;; Record type → structure
          ((record-type)
           (let* ((fields (record-type-fields ty))
                  (field-names (map (lambda (f)
                                     (if (field? f) (field-name f) ""))
                                   fields))
                  ;; Also extract field widths for disambiguation
                  (field-widths (map (lambda (f)
                                      (if (field? f)
                                          (let ((ft (field-type f)))
                                            (cond ((integer-type? ft)
                                                   (integer-type-width ft))
                                                  ((and (pair? ft) (eq? (car ft) 'boolean)) 1)
                                                  (else #f)))
                                          #f))
                                    fields))
                  ;; Match by BOTH field names AND field widths.
                  ;; Two records with the same field names but different
                  ;; types (e.g., (a : bits[8]) vs (a : bits[16])) must
                  ;; NOT match.
                  ;; Normalize field names to symbols for comparison (post-#118
                  ;; field names are symbols, but symtab may store strings).
                  (match (let ((norm-names (map sexp-name field-names)))
                           (let loop ((recs (symtab-all-record-types)))
                             (cond ((null? recs) #f)
                                   ((and (equal? (map sexp-name
                                                      (map car (cdr (car recs))))
                                                 norm-names)
                                         ;; Check widths match (3rd element of each field entry)
                                         (equal? (map caddr (cdr (car recs)))
                                                 field-widths))
                                    (car (car recs)))
                                   (else (loop (cdr recs)))))))
                  (struct-name (if match
                                  (if (string? match) (string->symbol match) match)
                                  'anon)))
             (if match
                 (list 'structure #f struct-name)
                 ;; Anonymous inline record: register in struct table
                 ;; with a unique name so cspc can find it.
                 (let* ((cspc-fields
                         (map (lambda (f)
                                (if (field? f)
                                    (let ((fn (field-name f)))
                                      (list 'decl1
                                            (make-id (if (string? fn) (string->symbol fn) fn))
                                            (convert-type-to-csp (field-type f))
                                            'none
                                            '()))
                                    f))
                              fields))
                        (anon-name (cast3c-register-anon-struct! cspc-fields)))
                   (list 'structure #f anon-name)))))

          ;; Array type
          ((array-type)
           (let* ((bounds (array-type-bounds ty))
                  (lo-raw (car bounds))
                  (hi-raw (cadr bounds))
                  ;; Resolve constant references (e.g., (id LAST) → 7)
                  (lo (let ((v (lower-resolve-const-expr lo-raw)))
                        (if (number? v) v lo-raw)))
                  (hi (let ((v (lower-resolve-const-expr hi-raw)))
                        (if (number? v) v hi-raw)))
                  (elem (convert-type-to-csp (caddr bounds))))
             (list 'array (list 'range lo hi) elem)))

          ;; Open array: (open-array-type ELEM) → (array (range 0 0) ELEM)
          ;; M3 codegen emits ARRAY OF T for open arrays.
          ;; The range (0 0) is a placeholder — open arrays have dynamic extent.
          ((open-array-type)
           (let ((elem (convert-type-to-csp (cadr ty))))
             (list 'array (list 'range 0 0) elem)))

          ;; Enum type: width = ceil-log2(count)
          ((enum-type)
           (let ((count (length (enum-type-vals ty))))
             (make-integer #f #f
                   (if (= count 0) 1 (bits-needed-unsigned (- count 1)))
                   '())))

          ;; Represents type: width from encoding
          ((represents-type)
           (let* ((inner (represents-type-abs ty))
                  (encoding (represents-type-encoding ty))
                  (enc-name-raw (if (and (pair? encoding)
                                         (eq? (car encoding) 'encoding-named))
                                    (cadr encoding) #f))
                  ;; Normalize encoding name to string for comparison.
                  ;; Parser produces symbols; older formats may have strings.
                  (enc-name (cond ((string? enc-name-raw) enc-name-raw)
                                  ((symbol? enc-name-raw)
                                   (symbol->string enc-name-raw))
                                  (else #f)))
                  (count (if (enum-type? inner)
                             (length (enum-type-vals inner)) 0))
                  (width (cond
                          ((and (equal? enc-name "onehot") (> count 0)) count)
                          ((and (or (equal? enc-name "ord") (equal? enc-name "gray"))
                                (> count 0))
                           (bits-needed-unsigned (- count 1)))
                          ((and (pair? encoding) (pair? (cdr encoding))
                                (pair? (cadr encoding)))
                           (let ((max-val (apply max
                                            (map (lambda (p)
                                                   (if (and (pair? p) (pair? (cdr p))
                                                            (number? (cadr p)))
                                                       (cadr p) 0))
                                                 (cdr encoding)))))
                             (bits-needed-unsigned max-val)))
                          (else (let ((inner-ty (convert-type-to-csp inner)))
                                  (if (integer-type? inner-ty)
                                      (integer-type-width inner-ty) '()))))))
             (make-integer #f #f width '())))

          ;; Channel type: convert data type
          ((channel-type)
           (convert-type-to-csp (channel-type-data-type ty)))

          ;; Process type: not a data type
          ((process-type) ty)

          ;; Port type: convert inner
          ((port-type) (convert-type-to-csp (cadr ty)))

          ;; member-access as type reference
          ((member-access)
           (let ((member (member-access-field ty)))
             (convert-type-to-csp
              (make-named-type member))))

          ;; Ghost types: option, map, seq
          ((option-type map-type seq-type) (make-integer #f #f '() '()))

          ;; Set type: bits[N] where N = enum member count.
          ;; The base type may be a named reference (id flag) or an
          ;; already-resolved inline (enum-type a b c d).
          ((set-type)
           (let* ((base-ty (set-type-base-type ty))
                  (count (cond
                          ;; Inline enum: count members directly
                          ((enum-type? base-ty)
                           (length (enum-type-vals base-ty)))
                          ;; Named reference: look up in symtab
                          (else
                           (let* ((type-name (csp-resolve-type-name base-ty))
                                  (enum-info (if type-name
                                                 (symtab-enum-info type-name 0)
                                                 #f)))
                             (if enum-info (length enum-info) 0))))))
             (if (> count 0)
                 (make-integer #f #f count '())
                 (make-integer #f #f '() '()))))

          ;; integer: already in cspc format. If width is empty but
          ;; ranges are present with unevaluated expressions like
          ;; (- 128), evaluate them and compute the width.
          ;; This handles int[-128..127] from the parser.
          ((integer)
           (let* ((branded (integer-type-const? ty))
                  (signed  (integer-type-signed? ty))
                  (width   (integer-type-width ty))
                  (ranges  (if (>= (length ty) 5) (integer-type-interval ty) '()))
                  ;; Wrap interval as cspc range format: (range lo hi)
                  ;; cspc's visit-stmt expects (range ...) for the interval field.
                  (cspc-ranges
                   (if (and (pair? ranges) (not (eq? (car ranges) 'range)))
                       (list 'range (car ranges) (cadr ranges))
                       ranges)))
             (if (and (or (null? width) (not (number? width)))
                      (pair? ranges))
                 ;; Evaluate range bounds and compute width
                 (let* ((lo (csp-eval-const-expr (car ranges)))
                        (hi (csp-eval-const-expr (cadr ranges))))
                   (if (and (number? lo) (number? hi))
                       (let ((w (if signed
                                    (bits-needed-signed lo hi)
                                    (bits-needed-unsigned hi))))
                         (make-integer branded signed w (list 'range lo hi)))
                       ;; Can't evaluate — pass through with cspc range format
                       (make-integer branded signed width cspc-ranges)))
                 ;; Width already set — pass through with cspc range format
                 (if (pair? cspc-ranges)
                     (make-integer branded signed width cspc-ranges)
                     ty))))

          ;; Default: pass through (boolean, string, etc.)
          (else ty)))))


;; --- Bit width helpers ---

(define (bits-needed-unsigned max-val)
  (if (<= max-val 0) 1
      (let loop ((n 0) (v 1))
        (if (> v max-val) n
            (loop (+ n 1) (* v 2))))))

;; Signed bit width using two's complement: the number of bits needed
;; to represent all values in [lo..hi] as signed two's complement.
;; Uses the same formula as types.scm's signed-width-for-type.
(define (bits-needed-signed lo hi)
  (let ((bits-lo (cond ((>= lo 0) (+ (bits-needed-unsigned lo) 1))
                       ((= lo -1) 1)
                       (else (+ (bits-needed-unsigned (- (+ lo 1))) 1))))
        (bits-hi (cond ((>= hi 0) (+ (bits-needed-unsigned hi) 1))
                       ((= hi -1) 1)
                       (else (+ (bits-needed-unsigned (- (+ hi 1))) 1)))))
    (max 1 (max bits-lo bits-hi))))


;; ===================================================================
;; Port converters
;; ===================================================================

;; Convert CHP-3 (ports ...) to cspc init declarations
(define (convert-ports-to-inits ports-clause)
  ;; ports-clause is (ports (port "name" dir type) ...)
  ;; Return a (sequence (var ...) ...) of port variable declarations
  (if (not (and (pair? ports-clause) (eq? (car ports-clause) 'ports)))
      '(sequence)
      (let ((port-list (cdr ports-clause)))
        `(sequence
           ,@(map (lambda (p)
                    (if (and (pair? p) (eq? (car p) 'port))
                        (let* ((pname (string->symbol (port-name p)))
                               (dir  (port-dir p))
                               (ty   (convert-type-to-csp (port-type p)))
                               (csp-dir (case dir
                                          ((-) 'in)
                                          ((+) 'out)
                                          ((+-) 'inout)
                                          (else 'none))))
                          ;; Ports in cspc init are channel-typed declarations
                          `(var ((decl (id ,pname)
                                       (channeltype ,pname
                                                    ,csp-dir ,ty)
                                       ,csp-dir ()))))
                        `(sequence)))
                  port-list)))))

;; Convert CHP-3 (ports ...) to cspc cellinfo
(define (convert-ports-to-cellinfo mod-name ports-clause)
  ;; Return: (cellinfo "ModName" "ModName" () (PORT-DEFS...))
  (let ((port-defs
         (if (and (pair? ports-clause) (eq? (car ports-clause) 'ports))
             (map (lambda (p)
                    (if (and (pair? p) (eq? (car p) 'port))
                        (let* ((pname (string->symbol (port-name p)))
                               (dir  (port-dir p))
                               (ty   (convert-type-to-csp (port-type p)))
                               (csp-dir (case dir
                                          ((-) 'in)
                                          ((+) 'out)
                                          ((+-) 'inout)
                                          (else 'none)))
                               ;; cspc wants (node #f width) for port types
                               (width (if (and (integer-type? ty)
                                               (number? (integer-type-width ty)))
                                          (integer-type-width ty)
                                          1)))
                          `(port-definition ,pname ,csp-dir (node #f ,width)))
                        '()))
                  (cdr ports-clause))
             '())))
    `(cellinfo ,mod-name ,mod-name () ,port-defs)))


;; ===================================================================
;; Pretty-print the converted cell for debugging
;; ===================================================================

(define (cast3-to-csp-pp flat-sexp)
  (let ((cell (cast3-to-csp flat-sexp)))
    (display ";; Converted cell:") (newline)
    (display ";; proc-name: ") (display (car cell)) (newline)
    (display ";; body:") (newline)
    (let ((body (list-ref (cadr cell) 6)))
      (pp-csp body 0))
    (newline)
    cell))

(define (pp-csp sexp indent)
  (cond
   ((not (pair? sexp))
    (display (make-string indent #\space))
    (display sexp) (newline))
   (else
    (display (make-string indent #\space))
    (display "(") (display (car sexp))
    (if (and (pair? (cdr sexp))
             (or (eq? (car sexp) 'sequence)
                 (eq? (car sexp) 'parallel)
                 (eq? (car sexp) 'nondet-if)
                 (eq? (car sexp) 'nondet-do)
                 (eq? (car sexp) 'do)))
        (begin
          (newline)
          (for-each (lambda (c) (pp-csp c (+ indent 2))) (cdr sexp))
          (display (make-string indent #\space))
          (display ")") (newline))
        (begin
          (for-each (lambda (c)
                      (display " ")
                      (write c))
                    (cdr sexp))
          (display ")") (newline))))))

(define (make-string n ch)
  (let loop ((i 0) (acc '()))
    (if (>= i n) (list->string acc)
        (loop (+ i 1) (cons ch acc)))))
