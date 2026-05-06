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
(define (guard-expr g) (cadr g))
(define (guard-body g) (cddr g))

;; --- elab-loop / elab-par-loop: (TAG IDX RANGE-EXPR BODY...) ---
(define (elab-loop-idx s) (cadr s))
(define (elab-loop-range s) (caddr s))
(define (elab-loop-body s) (cdddr s))

;; --- range: (range LO HI) ---
(define (range-lo r) (cadr r))
(define (range-hi r) (caddr r))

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

;; --- call: (call NAME ARGS...) ---
(define (call-name e) (cadr e))
(define (call-args e) (cddr e))

;; --- call-qualified: (call-qualified INTF FUNC ARGS...) ---
(define (call-qualified-intf e) (cadr e))
(define (call-qualified-func e) (caddr e))
(define (call-qualified-args e) (cdddr e))

;; --- bit-range: (bit-range EXPR HI LO) ---
(define (bit-range-expr e) (cadr e))
(define (bit-range-hi e) (caddr e))
(define (bit-range-lo e) (cadddr e))

;; --- array-access: (array-access BASE INDEX) ---
(define (array-access-base e) (cadr e))
(define (array-access-index e) (caddr e))

;; --- field-access: (field-access EXPR FIELDNAME) ---
(define (field-access-base e) (cadr e))
(define (field-access-field e) (caddr e))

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
           `(send ,(convert-expr-to-csp (stmt-arg1 stmt))
                  ,(convert-expr-to-csp (stmt-arg2 stmt))))

          ((recv)
           `(recv ,(convert-expr-to-csp (stmt-arg1 stmt))
                  ,(convert-expr-to-csp (stmt-arg2 stmt))))

          ;; --- Assignment ---
          ((assign)
           `(assign ,(convert-expr-to-csp (stmt-arg1 stmt))
                    ,(convert-expr-to-csp (stmt-arg2 stmt))))

          ;; --- Variable declarations (new format: var1/decl1) ---
          ((var1)
           ;; Already in new format, pass through
           stmt)

          ;; --- Selection ---
          ((nondet-if)
           ;; Already in new format, convert children
           (let ((guards (cdr stmt)))
             `(nondet-if
               ,@(map (lambda (gc)
                        (if (and (pair? gc) (eq? (car gc) 'guard))
                            (let* ((cond-expr (convert-expr-to-csp (guard-expr gc)))
                                   (body-stmts (guard-body gc))
                                   (body (if (= (length body-stmts) 1)
                                             (convert-stmt-to-csp (car body-stmts))
                                             `(sequence
                                                ,@(map convert-stmt-to-csp
                                                       body-stmts)))))
                              (list cond-expr body))
                            gc))
                      guards))))

          ((if)
           ;; Deterministic selection — convert to if
           (let ((guards (cdr stmt)))
             `(if
               ,@(map (lambda (gc)
                        (if (and (pair? gc) (eq? (car gc) 'guard))
                            (let* ((cond-expr (convert-expr-to-csp (guard-expr gc)))
                                   (body-stmts (guard-body gc))
                                   (body (if (= (length body-stmts) 1)
                                             (convert-stmt-to-csp (car body-stmts))
                                             `(sequence
                                                ,@(map convert-stmt-to-csp
                                                       body-stmts)))))
                              (list cond-expr body))
                            gc))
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
                   ;; sel-body is (nondet-if ...) or (if ...), convert to nondet-do/do
                   (if (and (pair? sel-body)
                            (eq? (car sel-body) 'nondet-if))
                       `(nondet-do ,@(cdr sel-body))
                       ;; fallback: wrap in do
                       `(do (#t ,(if (= (length body) 1)
                                     (convert-stmt-to-csp (car body))
                                     `(sequence
                                        ,@(map convert-stmt-to-csp body)))))))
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
           `(eval ,(convert-expr-to-csp (stmt-arg1 stmt))))

          ;; --- Print ---
          ((print)
           `(eval (apply (id print) ,(convert-expr-to-csp (stmt-arg1 stmt)))))

          ;; --- Elab loops ---
          ((elab-loop)
           ;; (elab-loop "i" (range lo hi) stmt ...)
           (let* ((idx (string->symbol (elab-loop-idx stmt)))
                  (range-expr (elab-loop-range stmt))
                  (body-stmts (elab-loop-body stmt))
                  (lo (convert-expr-to-csp (range-lo range-expr)))
                  (hi (convert-expr-to-csp (range-hi range-expr)))
                  (body (if (= (length body-stmts) 1)
                            (convert-stmt-to-csp (car body-stmts))
                            `(sequence
                               ,@(map convert-stmt-to-csp body-stmts)))))
             `(sequential-loop ,idx (range ,lo ,hi) ,body)))

          ((elab-par-loop)
           (let* ((idx (string->symbol (elab-loop-idx stmt)))
                  (range-expr (elab-loop-range stmt))
                  (body-stmts (elab-loop-body stmt))
                  (lo (convert-expr-to-csp (range-lo range-expr)))
                  (hi (convert-expr-to-csp (range-hi range-expr)))
                  (body (if (= (length body-stmts) 1)
                            (convert-stmt-to-csp (car body-stmts))
                            `(sequence
                               ,@(map convert-stmt-to-csp body-stmts)))))
             `(parallel-loop ,idx (range ,lo ,hi) ,body)))

          ;; --- Fallthrough: pass unknown nodes ---
          (else stmt)))))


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
         `(array-access ,(convert-expr-to-csp (array-access-base expr))
                        ,(convert-expr-to-csp (array-access-index expr))))

        ((field-access)
         ;; (field-access expr "fieldname") → (member-access expr fieldname)
         `(member-access ,(convert-expr-to-csp (field-access-base expr))
                         ,(string->symbol (field-access-field expr))))

        ((bit-range)
         ;; (bit-range expr hi lo) → (bits expr lo hi)
         `(bits ,(convert-expr-to-csp (bit-range-expr expr))
                ,(convert-expr-to-csp (bit-range-lo expr))
                ,(convert-expr-to-csp (bit-range-hi expr))))

        ;; --- Function calls ---
        ((call)
         ;; (call "funcname" arg ...) → (apply (id funcname) arg ...)
         `(apply (id ,(string->symbol (call-name expr)))
                 ,@(map convert-expr-to-csp (call-args expr))))

        ((call-qualified)
         ;; (call-qualified "Intf" "func" arg ...)
         ;;   → (apply (id Intf.func) arg ...)
         `(apply (id ,(string->symbol
                       (string-append (call-qualified-intf expr) "." (call-qualified-func expr))))
                 ,@(map convert-expr-to-csp (call-qualified-args expr))))

        ;; --- Type operations: pass value through ---
        ((succ) `(+ ,(convert-expr-to-csp (unop-arg expr)) 1))
        ((pred) `(- ,(convert-expr-to-csp (unop-arg expr)) 1))
        ((ord)  (convert-expr-to-csp (unop-arg expr)))

        ;; --- Reduce loops ---
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         (let* ((idx (string->symbol (reduce-idx expr)))
                (range-expr (reduce-range expr))
                (body (convert-expr-to-csp (reduce-body expr)))
                (lo (convert-expr-to-csp (range-lo range-expr)))
                (hi (convert-expr-to-csp (range-hi range-expr)))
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

(define (convert-type-to-csp ty)
  (if (not (pair? ty)) ty
      (let ((tag (car ty)))
        (case tag
          ;; nat-type lo hi → (integer #f #f width (lo hi))
          ((nat-type)
           (let* ((lo (range-type-lo ty))
                  (hi (range-type-hi ty))
                  (width (if (and (number? lo) (number? hi))
                             (bits-needed-unsigned hi)
                             '())))
             `(integer #f #f ,width (,lo ,hi))))

          ;; int-type lo hi → (integer #f #t width (lo hi))
          ((int-type)
           (let* ((lo (range-type-lo ty))
                  (hi (range-type-hi ty))
                  (width (if (and (number? lo) (number? hi))
                             (bits-needed-signed lo hi)
                             '())))
             `(integer #f #t ,width (,lo ,hi))))

          ;; bits-type W → (integer #f #f W (0 2^W-1))
          ((bits-type)
           (let ((w (unary-type-arg ty)))
             (if (number? w)
                 `(integer #f #f ,w (0 ,(- (expt 2 w) 1)))
                 `(integer #f #f ,w ()))))

          ;; sbits-type W → (integer #f #t W (...))
          ((sbits-type)
           (let ((w (unary-type-arg ty)))
             (if (number? w)
                 `(integer #f #t ,w (,(- (expt 2 (- w 1)))
                                     ,(- (expt 2 (- w 1)) 1)))
                 `(integer #f #t ,w ()))))

          ;; bool-type → (boolean #f)
          ((bool-type) '(boolean #f))

          ;; array-type lo hi elem → (array (range lo hi) elem-type)
          ((array-type)
           (let ((lo (array-type-lo ty))
                 (hi (array-type-hi ty))
                 (elem (convert-type-to-csp (array-type-elem ty))))
             `(array (range ,lo ,hi) ,elem)))

          ;; record-type → (structure #f "record") — simplified
          ((record-type) `(structure #f "record"))

          ;; channel-type data → (channeltype "anon" none data-type)
          ((channel-type)
           `(channeltype "anon" none ,(convert-type-to-csp (unary-type-arg ty))))

          ;; enum-type → integer encoding
          ((enum-type)
           (let ((count (length (cdr ty))))
             `(integer #f #f ,(bits-needed-unsigned (- count 1))
                       (0 ,(- count 1)))))

          ;; named-type, qualified-type: pass through as-is
          ;; (these should have been resolved by the elaborator)
          ((named-type) `(integer #f #f () ()))
          ((qualified-type) `(integer #f #f () ()))

          ;; nat-unbounded / int-unbounded → default int
          ((nat-unbounded int-unbounded) '(integer #f #f () ()))

          ;; process-type: not a data type in cspc
          ((process-type) '(integer #f #f () ()))

          ;; represents-type: use the underlying abstract type
          ((represents-type) (convert-type-to-csp (unary-type-arg ty)))

          ;; set-type: encode as integer
          ((set-type)
           (let ((base (convert-type-to-csp (unary-type-arg ty))))
             (if (and (pair? base) (eq? (car base) 'integer))
                 (let ((w (caddr base)))
                   (if (number? w)
                       `(integer #f #f ,(expt 2 w) ())
                       '(integer #f #f () ())))
                 '(integer #f #f () ()))))

          (else `(integer #f #f () ()))))))


;; --- Bit width helpers ---

(define (bits-needed-unsigned max-val)
  (if (<= max-val 0) 1
      (let loop ((n 0) (v 1))
        (if (> v max-val) n
            (loop (+ n 1) (* v 2))))))

(define (bits-needed-signed lo hi)
  (let ((abs-max (max (if (< lo 0) (- lo) lo)
                      (if (< hi 0) (- hi) hi))))
    (+ 1 (bits-needed-unsigned abs-max))))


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
                                       (channeltype ,(symbol->string pname)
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
                               (width (if (and (pair? ty)
                                               (eq? (car ty) 'integer)
                                               (number? (cadddr ty)))
                                          (cadddr ty)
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
