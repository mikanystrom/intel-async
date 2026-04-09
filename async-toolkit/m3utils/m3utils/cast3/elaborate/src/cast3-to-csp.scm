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
;; Top-level converter
;; ===================================================================

(define (cast3-to-csp flat-sexp)
  ;; flat-sexp is (flat-design (process "Mod" "T" (ports ...) block ...))
  (if (not (and (pair? flat-sexp) (eq? (car flat-sexp) 'flat-design)))
      (error "cast3-to-csp: expected (flat-design ...)"))
  (let* ((proc (cadr flat-sexp))
         (mod-name  (cadr proc))    ;; "Mod"
         (type-name (caddr proc))   ;; "T"
         (ports-clause (cadddr proc))  ;; (ports ...)
         (blocks (cddddr proc))     ;; remaining blocks: (chp ...) (subcells ...) etc.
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
          ((seq)
           `(sequence ,@(map convert-stmt-to-csp (cdr stmt))))

          ((par)
           `(parallel ,@(map convert-stmt-to-csp (cdr stmt))))

          ;; --- Communication ---
          ((send)
           `(send ,(convert-expr-to-csp (cadr stmt))
                  ,(convert-expr-to-csp (caddr stmt))))

          ((recv)
           `(recv ,(convert-expr-to-csp (cadr stmt))
                  ,(convert-expr-to-csp (cadr (cdr stmt)))))

          ;; --- Assignment ---
          ((assign)
           `(assign ,(convert-expr-to-csp (cadr stmt))
                    ,(convert-expr-to-csp (caddr stmt))))

          ;; --- Variable declarations ---
          ((var-decl)
           ;; (var-decl "name" type) → (var1 (decl1 name type))
           (let ((name (string->symbol (cadr stmt)))
                 (ty   (convert-type-to-csp (caddr stmt))))
             `(var1 (decl1 (id ,name) ,ty))))

          ((var-decl-init)
           ;; (var-decl-init "name" type expr)
           ;;   → (sequence (var1 (decl1 name type)) (assign (id name) expr))
           (let ((name (string->symbol (cadr stmt)))
                 (ty   (convert-type-to-csp (caddr stmt)))
                 (init (convert-expr-to-csp (cadddr stmt))))
             `(sequence
                (var1 (decl1 (id ,name) ,ty))
                (assign (id ,name) ,init))))

          ;; --- Selection ---
          ((sel)
           ;; (sel (guard g1 body1...) (guard g2 body2...) ...)
           ;;   → (nondet-if (g1 body1) (g2 body2) ...)
           ;; Use nondet-if as default; cspc will handle it.
           (let ((guards (cdr stmt)))
             `(nondet-if
               ,@(map (lambda (gc)
                        (if (and (pair? gc) (eq? (car gc) 'guard))
                            (let* ((cond-expr (convert-expr-to-csp (cadr gc)))
                                   (body-stmts (cddr gc))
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
           ;; (loop stmt ...) — check if body is a sel (→ do pattern)
           (let ((body (cdr stmt)))
             (if (and (= (length body) 1)
                      (pair? (car body))
                      (eq? (car (car body)) 'sel))
                 ;; loop wrapping sel → cspc "do" pattern
                 (let ((sel-body (convert-stmt-to-csp (car body))))
                   ;; sel-body is (nondet-if ...), convert to nondet-do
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
           `(eval ,(convert-expr-to-csp (cadr stmt))))

          ;; --- Print ---
          ((print)
           `(eval (apply (id print) ,(convert-expr-to-csp (cadr stmt)))))

          ;; --- Elab loops ---
          ((elab-loop)
           ;; (elab-loop "i" (range lo hi) stmt ...)
           (let* ((idx (string->symbol (cadr stmt)))
                  (range-expr (caddr stmt))
                  (body-stmts (cdddr stmt))
                  (lo (convert-expr-to-csp (cadr range-expr)))
                  (hi (convert-expr-to-csp (caddr range-expr)))
                  (body (if (= (length body-stmts) 1)
                            (convert-stmt-to-csp (car body-stmts))
                            `(sequence
                               ,@(map convert-stmt-to-csp body-stmts)))))
             `(sequential-loop ,idx (range ,lo ,hi) ,body)))

          ((elab-par-loop)
           (let* ((idx (string->symbol (cadr stmt)))
                  (range-expr (caddr stmt))
                  (body-stmts (cdddr stmt))
                  (lo (convert-expr-to-csp (cadr range-expr)))
                  (hi (convert-expr-to-csp (caddr range-expr)))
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
        ((ident)
         `(id ,(string->symbol (cadr expr))))

        ;; --- Qualified name ---
        ((qualified)
         ;; (qualified "Intf" "name") → (id Intf.name)
         `(id ,(string->symbol
                (string-append (cadr expr) "." (caddr expr)))))

        ;; --- Literals ---
        ((int-lit)  (cadr expr))
        ((hex-lit)  (cadr expr))
        ((bool-lit)
         (let ((v (cadr expr)))
           (cond ((eq? v 'true)  #t)
                 ((eq? v 'false) #f)
                 ((eq? v #t) #t)
                 ((eq? v #f) #f)
                 (else v))))
        ((string-lit) (cadr expr))

        ;; --- Binary operators: rename ---
        ((add) `(+  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((sub) `(-  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((mul) `(*  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((div) `(/  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((mod) `(%  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((exp) `(** ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))

        ((eq)  `(== ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((ne)  `(!= ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((lt)  `(<  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((gt)  `(>  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((le)  `(<= ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((ge)  `(>= ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))

        ((and) `(&  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((or)  `(|  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((xor) `(^  ,(convert-expr-to-csp (cadr expr))
                    ,(convert-expr-to-csp (caddr expr))))
        ((lshift) `(<< ,(convert-expr-to-csp (cadr expr))
                       ,(convert-expr-to-csp (caddr expr))))
        ((rshift) `(>> ,(convert-expr-to-csp (cadr expr))
                       ,(convert-expr-to-csp (caddr expr))))

        ;; --- Unary operators ---
        ((neg) `(- ,(convert-expr-to-csp (cadr expr))))
        ((not) `(not ,(convert-expr-to-csp (cadr expr))))
        ((pos) (convert-expr-to-csp (cadr expr)))

        ;; --- Probe ---
        ((probe) `(probe ,(convert-expr-to-csp (cadr expr))))

        ;; --- Access ---
        ((array-access)
         `(array-access ,(convert-expr-to-csp (cadr expr))
                        ,(convert-expr-to-csp (caddr expr))))

        ((field-access)
         ;; (field-access expr "fieldname") → (member-access expr fieldname)
         `(member-access ,(convert-expr-to-csp (cadr expr))
                         ,(string->symbol (caddr expr))))

        ((bit-range)
         ;; (bit-range expr hi lo) → (bits expr lo hi)
         `(bits ,(convert-expr-to-csp (cadr expr))
                ,(convert-expr-to-csp (cadddr expr))
                ,(convert-expr-to-csp (caddr expr))))

        ;; --- Function calls ---
        ((call)
         ;; (call "funcname" arg ...) → (apply (id funcname) arg ...)
         `(apply (id ,(string->symbol (cadr expr)))
                 ,@(map convert-expr-to-csp (cddr expr))))

        ((call-qualified)
         ;; (call-qualified "Intf" "func" arg ...)
         ;;   → (apply (id Intf.func) arg ...)
         `(apply (id ,(string->symbol
                       (string-append (cadr expr) "." (caddr expr))))
                 ,@(map convert-expr-to-csp (cdddr expr))))

        ;; --- Type operations: pass value through ---
        ((succ) `(+ ,(convert-expr-to-csp (cadr expr)) 1))
        ((pred) `(- ,(convert-expr-to-csp (cadr expr)) 1))
        ((ord)  (convert-expr-to-csp (cadr expr)))

        ;; --- Reduce loops ---
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         (let* ((idx (string->symbol (cadr expr)))
                (range-expr (caddr expr))
                (body (convert-expr-to-csp (cadddr expr)))
                (lo (convert-expr-to-csp (cadr range-expr)))
                (hi (convert-expr-to-csp (caddr range-expr)))
                (op (case tag
                      ((reduce-add) '+)
                      ((reduce-mul) '*)
                      ((reduce-and) '&)
                      ((reduce-or)  '|)
                      ((reduce-xor) '^))))
           `(loop-expression ,idx (range ,lo ,hi) ,op ,body)))

        ;; --- Anonymous array ---
        ((anon-array)
         ;; No direct equivalent; pass through as list of values
         (map convert-expr-to-csp (cdr expr)))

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
           (let* ((lo (cadr ty))
                  (hi (caddr ty))
                  (width (if (and (number? lo) (number? hi))
                             (bits-needed-unsigned hi)
                             '())))
             `(integer #f #f ,width (,lo ,hi))))

          ;; int-type lo hi → (integer #f #t width (lo hi))
          ((int-type)
           (let* ((lo (cadr ty))
                  (hi (caddr ty))
                  (width (if (and (number? lo) (number? hi))
                             (bits-needed-signed lo hi)
                             '())))
             `(integer #f #t ,width (,lo ,hi))))

          ;; bits-type W → (integer #f #f W (0 2^W-1))
          ((bits-type)
           (let ((w (cadr ty)))
             (if (number? w)
                 `(integer #f #f ,w (0 ,(- (expt 2 w) 1)))
                 `(integer #f #f ,w ()))))

          ;; sbits-type W → (integer #f #t W (...))
          ((sbits-type)
           (let ((w (cadr ty)))
             (if (number? w)
                 `(integer #f #t ,w (,(- (expt 2 (- w 1)))
                                     ,(- (expt 2 (- w 1)) 1)))
                 `(integer #f #t ,w ()))))

          ;; bool-type → (boolean #f)
          ((bool-type) '(boolean #f))

          ;; array-type lo hi elem → (array (range lo hi) elem-type)
          ((array-type)
           (let ((lo (cadr ty))
                 (hi (caddr ty))
                 (elem (convert-type-to-csp (cadddr ty))))
             `(array (range ,lo ,hi) ,elem)))

          ;; record-type → (structure #f "record") — simplified
          ((record-type) `(structure #f "record"))

          ;; channel-type data → (channeltype "anon" none data-type)
          ((channel-type)
           `(channeltype "anon" none ,(convert-type-to-csp (cadr ty))))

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

          ;; branded-type: unwrap
          ((branded-type) (convert-type-to-csp (cadr ty)))

          ;; represents-type: use the underlying abstract type
          ((represents-type) (convert-type-to-csp (cadr ty)))

          ;; set-type: encode as integer
          ((set-type)
           (let ((base (convert-type-to-csp (cadr ty))))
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
                        (let* ((name (string->symbol (cadr p)))
                               (dir  (caddr p))
                               (ty   (convert-type-to-csp (cadddr p)))
                               (csp-dir (case dir
                                          ((-) 'in)
                                          ((+) 'out)
                                          ((+-) 'inout)
                                          (else 'none))))
                          ;; Ports in cspc init are channel-typed declarations
                          `(var ((decl (id ,name)
                                       (channeltype ,(symbol->string name)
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
                        (let* ((name (string->symbol (cadr p)))
                               (dir  (caddr p))
                               (ty   (convert-type-to-csp (cadddr p)))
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
                          `(port-definition ,name ,csp-dir (node #f ,width)))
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
