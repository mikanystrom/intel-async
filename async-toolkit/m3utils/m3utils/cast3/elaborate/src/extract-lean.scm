;;; extract-lean.scm — Extract Lean 4 AST definitions from elaborated CHP-3 S-expressions
;;;
;;; This tool reads elaborated S-expressions (the subset of
;;; sexp-schema.md with no unresolved generics, no elab-loop,
;;; no elab-if, all types concrete) and emits a Lean 4 source file
;;; that constructs Cast3.Syntax values.
;;;
;;; Main entry point:
;;;   (extract-to-lean sexp output-path)
;;;
;;; The emitted .lean file imports Cast3.Syntax and defines
;;; constants of the appropriate AST types.

;; ============================================================
;; Lean code emitter — builds a string of Lean 4 source
;; ============================================================

;; Newline as a string — mscheme does not interpret \n in string literals
(define NL (string #\newline))

;; Indentation helper: n spaces
(define (indent n)
  (make-string n #\space))

;; Escape a string for Lean string literals
(define (lean-escape-string s)
  (let loop ((chars (string->list s)) (acc '()))
    (if (null? chars)
        (list->string (reverse acc))
        (let ((c (car chars)))
          (cond
            ((char=? c #\\) (loop (cdr chars) (cons #\\ (cons #\\ acc))))
            ((char=? c #\") (loop (cdr chars) (cons #\" (cons #\\ acc))))
            ((char=? c #\newline) (loop (cdr chars) (cons #\n (cons #\\ acc))))
            (else (loop (cdr chars) (cons c acc))))))))

;; Format a Lean string literal
(define (lean-string s)
  (string-append "\"" (lean-escape-string s) "\""))

;; ============================================================
;; Expression emitter
;; ============================================================

(define (emit-expr sexp)
  (cond
    ;; Raw numbers (from elaborated/resolved types)
    ((number? sexp)
     (if (< sexp 0)
         (string-append "Expr.intLit (" (number->string sexp) ")")
         (string-append "Expr.intLit " (number->string sexp))))
    ;; Raw booleans
    ((boolean? sexp)
     (string-append "Expr.boolLit " (if sexp "true" "false")))
    ;; Raw strings
    ((string? sexp)
     (string-append "Expr.stringLit " (lean-string sexp)))
    ;; Atoms
    ((and (pair? sexp) (eq? (car sexp) 'ident))
     (string-append "Expr.ident " (lean-string (cadr sexp))))

    ((and (pair? sexp) (eq? (car sexp) 'qualified))
     (string-append "Expr.qualified " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp))))

    ((and (pair? sexp) (eq? (car sexp) 'int-lit))
     (let ((v (cadr sexp)))
       (if (< v 0)
           (string-append "Expr.intLit (" (number->string v) ")")
           (string-append "Expr.intLit " (number->string v)))))

    ((and (pair? sexp) (eq? (car sexp) 'hex-lit))
     (let ((v (cadr sexp)))
       (if (< v 0)
           (string-append "Expr.hexLit (" (number->string v) ")")
           (string-append "Expr.hexLit " (number->string v)))))

    ((and (pair? sexp) (eq? (car sexp) 'bool-lit))
     (string-append "Expr.boolLit "
                    (if (cadr sexp) "true" "false")))

    ((and (pair? sexp) (eq? (car sexp) 'string-lit))
     (string-append "Expr.stringLit " (lean-string (cadr sexp))))

    ;; Binary operators
    ((and (pair? sexp) (memq (car sexp)
           '(add sub mul div mod exp eq ne lt gt le ge
             and or xor lshift rshift
             bit-and bit-or bit-xor
             && ||)))
     (let ((op (symbol->string (car sexp)))
           ;; Map sexp names to Lean constructor names
           (lean-name (case (car sexp)
                        ((add) "add") ((sub) "sub") ((mul) "mul")
                        ((div) "div") ((mod) "mod") ((exp) "exp")
                        ((eq) "eq") ((ne) "ne") ((lt) "lt")
                        ((gt) "gt") ((le) "le") ((ge) "ge")
                        ((and bit-and &&) "and") ((or bit-or ||) "or")
                        ((xor bit-xor) "xor")
                        ((lshift) "lshift") ((rshift) "rshift"))))
       (string-append "(Expr." lean-name " "
                      (emit-expr-parens (cadr sexp)) " "
                      (emit-expr-parens (caddr sexp)) ")")))

    ;; Unary operators
    ((and (pair? sexp) (eq? (car sexp) 'neg))
     (string-append "(Expr.neg " (emit-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (or (eq? (car sexp) 'not) (eq? (car sexp) 'bit-not)))
     (string-append "(Expr.not " (emit-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'pos))
     (string-append "(Expr.pos " (emit-expr-parens (cadr sexp)) ")"))

    ;; Access
    ((and (pair? sexp) (eq? (car sexp) 'field-access))
     (string-append "(Expr.fieldAccess " (emit-expr-parens (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'array-access))
     (string-append "(Expr.arrayAccess " (emit-expr-parens (cadr sexp))
                    " " (emit-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'bit-range))
     (string-append "(Expr.bitRange " (emit-expr-parens (cadr sexp))
                    " " (emit-expr-parens (caddr sexp))
                    " " (emit-expr-parens (cadddr sexp)) ")"))

    ;; Pack/unpack
    ((and (pair? sexp) (eq? (car sexp) 'unpack))
     (string-append "(Expr.unpack " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'pack))
     (string-append "(Expr.pack " (emit-expr-parens (cadr sexp)) ")"))

    ;; Probe
    ((and (pair? sexp) (eq? (car sexp) 'probe))
     (string-append "(Expr.probe " (emit-expr-parens (cadr sexp)) ")"))

    ;; Function call
    ((and (pair? sexp) (eq? (car sexp) 'call))
     (string-append "(Expr.call " (lean-string (cadr sexp))
                    " " (emit-lean-list (cddr sexp) emit-expr-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'call-qualified))
     (string-append "(Expr.callQualified " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp))
                    " " (emit-lean-list (cdddr sexp) emit-expr-parens) ")"))

    ;; Type operations
    ((and (pair? sexp) (eq? (car sexp) 'bitsize))
     (string-append "(Expr.bitsize " (emit-type-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'bytesize))
     (string-append "(Expr.bytesize " (emit-type-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'first))
     (string-append "(Expr.first " (emit-type-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'last))
     (string-append "(Expr.last " (emit-type-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'succ))
     (string-append "(Expr.succ " (emit-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'pred))
     (string-append "(Expr.pred " (emit-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'ord))
     (string-append "(Expr.ord " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'val))
     (string-append "(Expr.val " (emit-expr-parens (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'rep))
     (string-append "(Expr.rep " (emit-expr-parens (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'abstract))
     (string-append "(Expr.abstract " (emit-expr-parens (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'decode))
     (string-append "(Expr.decode " (emit-expr-parens (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ;; Reduction loops: (reduce-add "i" (range lo hi) body)
    ((and (pair? sexp) (memq (car sexp)
           '(reduce-add reduce-mul reduce-and reduce-or reduce-xor)))
     (let* ((lean-name (case (car sexp)
                         ((reduce-add) "reduceAdd")
                         ((reduce-mul) "reduceMul")
                         ((reduce-and) "reduceAnd")
                         ((reduce-or)  "reduceOr")
                         ((reduce-xor) "reduceXor")))
            (var-name (cadr sexp))
            (range-sexp (caddr sexp))
            (lo (cadr range-sexp))
            (hi (caddr range-sexp))
            (body (cadddr sexp)))
       (string-append "(Expr." lean-name " " (lean-string var-name)
                      " " (emit-expr-parens lo)
                      " " (emit-expr-parens hi)
                      " " (emit-expr-parens body) ")")))

    (else
     (error "emit-expr: unknown expression form" sexp))))

;; Wrap in parens only if needed (already has outer parens from compound forms)
(define (emit-expr-parens sexp)
  (let ((s (emit-expr sexp)))
    ;; Simple atoms don't need parens; compound forms already have them
    (if (char=? (string-ref s 0) #\()
        s
        (string-append "(" s ")"))))

;; ============================================================
;; Type expression emitter
;; ============================================================

(define (emit-type-expr sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'nat-type))
     (string-append "(TypeExpr.natType "
                    (emit-expr-parens (cadr sexp)) " "
                    (emit-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'nat-sugar-type))
     (string-append "(TypeExpr.natSugar " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'int-type))
     (string-append "(TypeExpr.intType "
                    (emit-expr-parens (cadr sexp)) " "
                    (emit-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'int-sugar-type))
     (string-append "(TypeExpr.intSugar " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'bits-type))
     (string-append "(TypeExpr.bitsType " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'sbits-type))
     (string-append "(TypeExpr.sbitsType " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'bool-type))
     "TypeExpr.boolType")

    ((and (pair? sexp) (eq? (car sexp) 'int-unbounded))
     "TypeExpr.intUnbounded")

    ((and (pair? sexp) (eq? (car sexp) 'nat-unbounded))
     "TypeExpr.natUnbounded")

    ((and (pair? sexp) (eq? (car sexp) 'named-type))
     (string-append "(TypeExpr.namedType " (lean-string (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'qualified-type))
     (string-append "(TypeExpr.qualifiedType " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'process-type))
     (string-append "(TypeExpr.processType "
                    (emit-lean-list (cdr sexp) emit-port-decl-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'record-type))
     (string-append "(TypeExpr.recordType "
                    (emit-lean-list (cdr sexp) emit-field-decl-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'enum-type))
     (string-append "(TypeExpr.enumType "
                    (emit-lean-list (cdr sexp)
                                   (lambda (v) (lean-string v))) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'option-type))
     (string-append "(TypeExpr.optionType " (emit-type-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'map-type))
     (string-append "(TypeExpr.mapType " (emit-type-expr-parens (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'seq-type))
     (string-append "(TypeExpr.seqType " (emit-type-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'set-type))
     (string-append "(TypeExpr.setType " (emit-type-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'array-type))
     (string-append "(TypeExpr.arrayType "
                    (emit-expr-parens (cadr sexp)) " "
                    (emit-expr-parens (caddr sexp)) " "
                    (emit-type-expr-parens (cadddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'channel-type))
     (string-append "(TypeExpr.channelType "
                    (emit-type-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'represents-type))
     (string-append "(TypeExpr.representsType "
                    (emit-type-expr-parens (cadr sexp)) " "
                    (emit-encoding (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'branded-type))
     (string-append "(TypeExpr.brandedType "
                    (emit-type-expr-parens (cadr sexp)) ")"))

    (else
     (error "emit-type-expr: unknown type expression form" sexp))))

(define (emit-type-expr-parens sexp)
  (let ((s (emit-type-expr sexp)))
    (if (char=? (string-ref s 0) #\()
        s
        (string-append "(" s ")"))))

;; ============================================================
;; Encoding strategy emitter
;; ============================================================

(define (emit-encoding sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'encoding-named))
     (let ((name (cadr sexp)))
       (cond
         ((string=? name "ord")    "EncodingStrategy.Ord")
         ((string=? name "onehot") "EncodingStrategy.OneHot")
         ((string=? name "gray")   "EncodingStrategy.Gray")
         (else (error "emit-encoding: unknown named encoding" name)))))
    ((and (pair? sexp) (eq? (car sexp) 'encoding-explicit))
     (string-append "(EncodingStrategy.Explicit "
                    (emit-lean-list (cdr sexp)
                      (lambda (pair)
                        (string-append "(" (lean-string (car pair))
                                       ", " (number->string (cadr pair)) ")")))
                    ")"))
    (else (error "emit-encoding: unknown encoding form" sexp))))

;; ============================================================
;; Port and field declaration emitters
;; ============================================================

(define (emit-direction dir)
  (cond
    ((eq? dir '-) "Direction.In")
    ((eq? dir '+) "Direction.Out")
    ((eq? dir '+-) "Direction.InOut")
    (else (error "emit-direction: unknown direction" dir))))

(define (emit-port-decl sexp)
  ;; (port "Name" dir type-expr) or (strap-port "Name" dir type-expr)
  (if (eq? (car sexp) 'strap-port)
      (string-append "(PortDecl.strapPort " (lean-string (cadr sexp))
                     " " (emit-type-expr-parens (cadddr sexp)) ")")
      (string-append "(PortDecl.port " (lean-string (cadr sexp))
                     " " (emit-direction (caddr sexp))
                     " " (emit-type-expr-parens (cadddr sexp)) ")")))

(define (emit-port-decl-parens sexp)
  (emit-port-decl sexp))

(define (emit-field-decl sexp)
  ;; (field "Name" type-expr)
  (string-append "(FieldDecl.field " (lean-string (cadr sexp))
                 " " (emit-type-expr-parens (caddr sexp)) ")"))

(define (emit-field-decl-parens sexp)
  (emit-field-decl sexp))

;; ============================================================
;; Statement emitter
;; ============================================================

(define (emit-stmt sexp)
  (cond
    ;; Variable declarations
    ((and (pair? sexp) (eq? (car sexp) 'var-decl))
     (string-append "(Stmt.varDecl " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'var-decl-init))
     (string-append "(Stmt.varDeclInit " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp))
                    " " (emit-expr-parens (cadddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'ghost-var-decl))
     (string-append "(Stmt.ghostVarDecl " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'ghost-var-decl-init))
     (string-append "(Stmt.ghostVarDeclInit " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp))
                    " " (emit-expr-parens (cadddr sexp)) ")"))

    ;; Assignments
    ((and (pair? sexp) (eq? (car sexp) 'assign))
     (string-append "(Stmt.assign " (emit-expr-parens (cadr sexp))
                    " " (emit-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'ghost-assign))
     (string-append "(Stmt.ghostAssign " (emit-expr-parens (cadr sexp))
                    " " (emit-expr-parens (caddr sexp)) ")"))

    ;; Communication
    ((and (pair? sexp) (eq? (car sexp) 'send))
     (string-append "(Stmt.send " (emit-expr-parens (cadr sexp))
                    " " (emit-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'recv))
     (string-append "(Stmt.recv " (emit-expr-parens (cadr sexp))
                    " " (emit-expr-parens (caddr sexp)) ")"))

    ;; Control
    ((and (pair? sexp) (eq? (car sexp) 'skip))
     "Stmt.skip")

    ((and (pair? sexp) (eq? (car sexp) 'assert))
     (string-append "(Stmt.assert " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'print))
     (string-append "(Stmt.print " (emit-expr-parens (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'seq))
     (string-append "(Stmt.seq "
                    (emit-lean-list (cdr sexp) emit-stmt-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'par))
     (string-append "(Stmt.par "
                    (emit-lean-list (cdr sexp) emit-stmt-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'sel))
     (string-append "(Stmt.sel "
                    (emit-lean-list (cdr sexp) emit-guard-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'det-sel))
     (string-append "(Stmt.sel "
                    (emit-lean-list (cdr sexp) emit-guard-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'ndet-sel))
     (string-append "(Stmt.sel "
                    (emit-lean-list (cdr sexp) emit-guard-parens) ")"))

    ;; simple-if: (simple-if (guard cond body)) — single-arm selection
    ((and (pair? sexp) (eq? (car sexp) 'simple-if))
     (string-append "(Stmt.sel "
                    (emit-lean-list (cdr sexp) emit-guard-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'loop))
     (string-append "(Stmt.loop "
                    (emit-lean-list (cdr sexp) emit-stmt-parens) ")"))

    ;; Elaboration-time loops (should not appear in elaborated output,
    ;; but we handle them for completeness)
    ((and (pair? sexp) (eq? (car sexp) 'elab-loop))
     (let* ((var (cadr sexp))
            (range (caddr sexp))
            (lo (cadr range))
            (hi (caddr range)))
       (string-append "(Stmt.elabLoop " (lean-string var)
                      " " (emit-expr-parens lo)
                      " " (emit-expr-parens hi)
                      " " (emit-lean-list (cdddr sexp) emit-stmt-parens) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'elab-par-loop))
     (let* ((var (cadr sexp))
            (range (caddr sexp))
            (lo (cadr range))
            (hi (caddr range)))
       (string-append "(Stmt.elabParLoop " (lean-string var)
                      " " (emit-expr-parens lo)
                      " " (emit-expr-parens hi)
                      " " (emit-lean-list (cdddr sexp) emit-stmt-parens) ")")))

    (else
     (error "emit-stmt: unknown statement form" sexp))))

(define (emit-stmt-parens sexp)
  (let ((s (emit-stmt sexp)))
    (if (char=? (string-ref s 0) #\()
        s
        (string-append "(" s ")"))))

;; ============================================================
;; Guard emitter
;; ============================================================

(define (emit-guard sexp)
  ;; (guard expr stmt ...) or (else-guard stmt ...)
  (if (eq? (car sexp) 'else-guard)
      (string-append "(Guard.guard (Expr.boolLit true) "
                     (emit-lean-list (cdr sexp) emit-stmt-parens) ")")
      (string-append "(Guard.guard " (emit-expr-parens (cadr sexp))
                     " " (emit-lean-list (cddr sexp) emit-stmt-parens) ")")))

(define (emit-guard-parens sexp)
  (emit-guard sexp))

;; ============================================================
;; Subcell statement emitter
;; ============================================================

(define (emit-subcell-stmt sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'chan-decl))
     (string-append "(SubcellStmt.chanDecl " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'instance))
     (let* ((name (cadr sexp))
            (ty (caddr sexp))
            (actuals-sexp (cadddr sexp))
            (rest (cddddr sexp))
            (bindings-sexp (if (pair? rest) (car rest) '(bindings)))
            ;; Check for optional strap-bindings entry
            (strap-sexp (if (and (pair? rest) (pair? (cdr rest))
                                (pair? (cadr rest))
                                (eq? (car (cadr rest)) 'strap-bindings))
                            (cadr rest) #f))
            (strap-str (if strap-sexp
                           (string-append " /- straps: "
                             (apply string-append
                               (map (lambda (sb)
                                      (string-append (car sb) "=" (number->string (cdr sb)) " "))
                                    (cdr strap-sexp)))
                             "-/")
                           "")))
       (string-append "(SubcellStmt.instance " (lean-string name)
                      " " (emit-type-expr-parens ty)
                      " " (emit-lean-list (cdr actuals-sexp) emit-expr-parens)
                      " " (emit-lean-list (cdr bindings-sexp) emit-expr-parens)
                      strap-str ")")))

    ;; Elaboration-time (should not appear in elaborated output,
    ;; but handled for completeness, matching Stmt.elabLoop treatment)
    ((and (pair? sexp) (eq? (car sexp) 'elab-loop))
     (let* ((var (cadr sexp))
            (range (caddr sexp))
            (lo (cadr range))
            (hi (caddr range)))
       (string-append "(SubcellStmt.elabLoop " (lean-string var)
                      " " (emit-expr-parens lo)
                      " " (emit-expr-parens hi)
                      " " (emit-lean-list (cdddr sexp) emit-subcell-stmt-parens) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'elab-if))
     (string-append "(SubcellStmt.elabIf " (emit-expr-parens (cadr sexp))
                    " " (emit-lean-list (cddr sexp) emit-subcell-stmt-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'alias))
     (string-append "(SubcellStmt.alias " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'replace))
     (string-append "(SubcellStmt.replace " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    (else
     (error "emit-subcell-stmt: unknown subcell form" sexp))))

(define (emit-subcell-stmt-parens sexp)
  (emit-subcell-stmt sexp))

;; cddddr helper
(define (cddddr x) (cdr (cdddr x)))

;; ============================================================
;; Process block emitter
;; ============================================================

(define (emit-process-block sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'chp))
     (string-append "(ProcessBlock.chp "
                    (emit-lean-list (cdr sexp) emit-stmt-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'subcells))
     (string-append "(ProcessBlock.subcells "
                    (emit-lean-list (cdr sexp) emit-subcell-stmt-parens) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'prs))
     (string-append "(ProcessBlock.prs " (lean-string (cadr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'env))
     (string-append "(ProcessBlock.env "
                    (emit-lean-list (cdr sexp) emit-named-env-parens) ")"))

    (else
     (error "emit-process-block: unknown block form" sexp))))

(define (emit-process-block-parens sexp)
  (emit-process-block sexp))

;; ============================================================
;; Named environment emitter
;; ============================================================

(define (emit-named-env sexp)
  ;; (named-env "Name" block ...)
  (string-append "(NamedEnv.namedEnv " (lean-string (cadr sexp))
                 " " (emit-lean-list (cddr sexp) emit-process-block-parens) ")"))

(define (emit-named-env-parens sexp)
  (emit-named-env sexp))

;; ============================================================
;; Lean list emitter: [e1, e2, ...]
;; ============================================================

(define (emit-lean-list items emitter)
  (if (null? items)
      "[]"
      (string-append "["
                     (let loop ((xs items) (first? #t))
                       (if (null? xs)
                           "]"
                           (string-append
                            (if first? "" ", ")
                            (emitter (car xs))
                            (loop (cdr xs) #f)))))))

;; ============================================================
;; Formal parameter emitter
;; ============================================================

(define (emit-formal sexp)
  ;; Two formats:
  ;;   (formal "Name" dir type-expr)  — with direction
  ;;   (formal "Name" type-expr)      — without direction (default: -)
  (if (null? (cdddr sexp))
      ;; 3-element: no direction
      (string-append "(FormalParam.formal " (lean-string (cadr sexp))
                     " Direction.In"
                     " " (emit-type-expr-parens (caddr sexp)) ")")
      ;; 4-element: has direction
      (string-append "(FormalParam.formal " (lean-string (cadr sexp))
                     " " (emit-direction (caddr sexp))
                     " " (emit-type-expr-parens (cadddr sexp)) ")")))

;; ============================================================
;; Declaration emitter
;; ============================================================

(define (emit-decl sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'type-def))
     (string-append "(Decl.typeDef " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'type-opaque))
     (string-append "(Decl.typeOpaque " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'type-branded))
     (string-append "(Decl.typeBranded " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'const-def))
     (string-append "(Decl.constDef " (lean-string (cadr sexp))
                    " " (emit-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'func-def))
     (let ((name (cadr sexp))
           (formals-sexp (caddr sexp))  ;; (formals formal ...)
           (ret (cadddr sexp))
           (body (car (cddddr sexp))))
       (string-append "(Decl.funcDef " (lean-string name)
                      " " (emit-lean-list (cdr formals-sexp) emit-formal)
                      " " (emit-type-expr-parens ret)
                      " " (emit-stmt-parens body) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'func-external))
     (let ((name (cadr sexp))
           (formals-sexp (caddr sexp))
           (ret (cadddr sexp)))
       (string-append "(Decl.funcExternal " (lean-string name)
                      " " (emit-lean-list (cdr formals-sexp) emit-formal)
                      " " (emit-type-expr-parens ret) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'assume))
     (string-append "(Decl.assume_ " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'guarantee))
     (string-append "(Decl.guarantee " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'invariant))
     (string-append "(Decl.invariant " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'ghost-var))
     (string-append "(Decl.ghostVar " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ;; Reveal with process body
    ((and (pair? sexp) (eq? (car sexp) 'reveal)
          (pair? (caddr sexp)) (eq? (car (caddr sexp)) 'process))
     (let ((name (cadr sexp))
           (blocks (cdr (caddr sexp))))  ;; skip 'process tag
       (string-append "(Decl.revealProcess " (lean-string name)
                      " " (emit-lean-list blocks emit-process-block-parens) ")")))

    ;; Reveal without process (type reveal in interface)
    ((and (pair? sexp) (eq? (car sexp) 'reveal))
     (string-append "(Decl.reveal " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ((and (pair? sexp) (eq? (car sexp) 'reveal-partial))
     (string-append "(Decl.revealPartial " (lean-string (cadr sexp))
                    " " (emit-type-expr-parens (caddr sexp)) ")"))

    ;; Abstraction declarations
    ((and (pair? sexp) (memq (car sexp) '(abstraction abstraction-forward)))
     (let* ((concrete (cadr sexp))
            (abstract (caddr sexp))
            (concrete-s (if (string? concrete) concrete
                            (string-append (cadr concrete) "." (caddr concrete))))
            (abstract-s (if (string? abstract) abstract
                            (string-append (cadr abstract) "." (caddr abstract))))
            (rest (cdddr sexp))
            (alpha-node (if (pair? rest) (car rest) #f))
            (gamma-node (if (and (pair? rest) (pair? (cdr rest))) (cadr rest) #f))
            (alpha-name (if (and alpha-node (pair? alpha-node)) (cadr alpha-node) "alpha"))
            (gamma-name (if (and gamma-node (pair? gamma-node)) (cadr gamma-node) "gamma")))
       (string-append "(Decl.abstraction "
                      (lean-string concrete-s) " "
                      (lean-string abstract-s) " "
                      (lean-string alpha-name) " "
                      (lean-string gamma-name) ")")))

    (else
     (error "emit-decl: unknown declaration form" sexp))))

;; ============================================================
;; Import emitter
;; ============================================================

(define (emit-import sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'import))
     (string-append "(ImportDecl.import_ " (lean-string (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'import-as))
     (string-append "(ImportDecl.importAs " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'from-import))
     (string-append "(ImportDecl.fromImport " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'from-import-as))
     (string-append "(ImportDecl.fromImportAs " (lean-string (cadr sexp))
                    " " (lean-string (caddr sexp))
                    " " (lean-string (cadddr sexp)) ")"))
    (else (error "emit-import: unknown import form" sexp))))

;; ============================================================
;; Generic param emitter
;; ============================================================

(define (emit-generic-param sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'param-interface))
     (string-append "(GenericParam.paramInterface " (lean-string (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'param-nat))
     (string-append "(GenericParam.paramNat " (lean-string (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'param-int))
     (string-append "(GenericParam.paramInt " (lean-string (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'param-bool))
     (string-append "(GenericParam.paramBool " (lean-string (cadr sexp)) ")"))
    ((and (pair? sexp) (eq? (car sexp) 'param-function))
     (let ((name (cadr sexp))
           (formals-sexp (caddr sexp))
           (ret (cadddr sexp)))
       (string-append "(GenericParam.paramFunction " (lean-string name)
                      " " (emit-lean-list (cdr formals-sexp) emit-formal)
                      " " (emit-type-expr-parens ret) ")")))
    (else (error "emit-generic-param: unknown param form" sexp))))

;; ============================================================
;; Top-level emitter
;; ============================================================

(define (emit-top-level sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'interface))
     (let* ((name (cadr sexp))
            (rest (cddr sexp))
            (imports (filter-imports rest))
            (decls (filter-non-imports rest)))
       (string-append "(TopLevel.interface_ " (lean-string name)
                      (string-append NL "    ") (emit-lean-list imports emit-import)
                      (string-append NL "    ") (emit-lean-list decls emit-decl) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'module))
     (let* ((name (cadr sexp))
            (exports-sexp (caddr sexp))  ;; (exports "Intf" ...)
            (rest (cdddr sexp))
            (imports (filter-imports rest))
            (body (filter-non-imports rest)))
       (string-append "(TopLevel.module_ " (lean-string name)
                      (string-append NL "    ") (emit-lean-list (cdr exports-sexp) lean-string)
                      (string-append NL "    ") (emit-lean-list imports emit-import)
                      (string-append NL "    ") (emit-lean-list body emit-decl) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'generic-interface))
     (let* ((name (cadr sexp))
            (params-sexp (caddr sexp))  ;; (params param ...)
            (rest (cdddr sexp))
            (imports (filter-imports rest))
            (decls (filter-non-imports rest)))
       (string-append "(TopLevel.genericInterface " (lean-string name)
                      (string-append NL "    ") (emit-lean-list (cdr params-sexp) emit-generic-param)
                      (string-append NL "    ") (emit-lean-list imports emit-import)
                      (string-append NL "    ") (emit-lean-list decls emit-decl) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'generic-module))
     (let* ((name (cadr sexp))
            (params-sexp (caddr sexp))
            (exports-sexp (cadddr sexp))
            (rest (cddddr sexp))
            (imports (filter-imports rest))
            (body (filter-non-imports rest)))
       (string-append "(TopLevel.genericModule " (lean-string name)
                      (string-append NL "    ") (emit-lean-list (cdr params-sexp) emit-generic-param)
                      (string-append NL "    ") (emit-lean-list (cdr exports-sexp) lean-string)
                      (string-append NL "    ") (emit-lean-list imports emit-import)
                      (string-append NL "    ") (emit-lean-list body emit-decl) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'interface-inst))
     (let ((name (cadr sexp))
           (generic (caddr sexp))
           (actuals-sexp (cadddr sexp)))
       (string-append "(TopLevel.interfaceInst " (lean-string name)
                      " " (lean-string generic)
                      " " (emit-lean-list (cdr actuals-sexp) emit-expr-parens) ")")))

    ((and (pair? sexp) (eq? (car sexp) 'module-extends))
     (let ((name (cadr sexp))
           (parent (caddr sexp)))
       (string-append "(TopLevel.moduleExtends " (lean-string name)
                      " " (lean-string parent)
                      " " (emit-lean-list (cdddr sexp) emit-subcell-stmt-parens) ")")))

    (else
     (error "emit-top-level: unknown top-level form" sexp))))

;; Helpers to separate imports from other declarations in a body list
(define (is-import? sexp)
  (and (pair? sexp)
       (memq (car sexp) '(import import-as from-import from-import-as))))

(define (filter-imports lst)
  (filter is-import? lst))

(define (filter-non-imports lst)
  (filter (lambda (x) (not (is-import? x))) lst))

;; R5RS filter (in case not built in)
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

;; ============================================================
;; Cast3File emitter
;; ============================================================

(define (emit-cast3-file sexp)
  ;; (cast3-file decl ...)
  (let ((decls (cdr sexp)))
    (string-append (string-append "Cast3File.mk" NL "  ")
                   (emit-lean-list decls
                     (lambda (d)
                       (string-append (string-append NL "    ") (emit-top-level d)))))))

;; ============================================================
;; Main entry point
;; ============================================================

;;; (extract-to-lean sexp output-path)
;;;
;;; Given a CAST-3 S-expression (a cast3-file or a single process
;;; reveal), emit a Lean 4 source file at output-path.
;;;
;;; If the input is a (cast3-file ...), emits a def of type Cast3File.
;;; If the input is a (process ...), emits a def with ProcessBlock list.
(define (extract-to-lean sexp output-path)
  (let* ((lean-name (path->lean-name output-path))
         (body (cond
                 ;; Full file
                 ((and (pair? sexp) (eq? (car sexp) 'cast3-file))
                  (string-append
                   (string-append "def " lean-name " : Cast3.Cast3File :=" NL "  ")
                   (emit-cast3-file sexp)))
                 ;; Single process
                 ((and (pair? sexp) (eq? (car sexp) 'process))
                  (string-append
                   (string-append "def " lean-name " : List Cast3.ProcessBlock :=" NL "  ")
                   (emit-lean-list (cdr sexp) emit-process-block-parens)))
                 (else
                  (error "extract-to-lean: expected cast3-file or process"
                         (car sexp)))))
         (content (string-append
                   (string-append "-- Auto-generated by extract-lean.scm" NL)
                   (string-append "-- Do not edit." NL)
                   (string-append "import Cast3.Syntax" NL)
                   NL
                   (string-append "open Cast3" NL)
                   NL
                   (string-append body NL))))
    (call-with-output-file output-path
      (lambda (port)
        (display content port)))
    (display (string-append "Wrote " output-path NL))))

;; Extract a Lean-friendly name from a file path
;; "/foo/bar/Buffer.lean" -> "Buffer"
(define (path->lean-name path)
  (let* ((base (basename path))
         (name (strip-extension base ".lean")))
    (if (string=? name base)
        (strip-extension base ".txt")  ;; fallback
        name)))

(define (basename path)
  (let loop ((chars (reverse (string->list path))) (acc '()))
    (cond ((null? chars) (list->string acc))
          ((char=? (car chars) #\/) (list->string acc))
          (else (loop (cdr chars) (cons (car chars) acc))))))

(define (strip-extension name ext)
  (let ((nlen (string-length name))
        (elen (string-length ext)))
    (if (and (>= nlen elen)
             (string=? (substring name (- nlen elen) nlen) ext))
        (substring name 0 (- nlen elen))
        name)))

;; ============================================================
;; Self-test: buffer example
;; ============================================================

;;; Run (test-buffer) to verify the extraction on the Buffer example
;;; from buffer.expected.sexp.
(define (test-buffer)
  (let ((buffer-sexp
         '(cast3-file
            (interface "Buffer"
              (type-opaque "T"
                (process-type
                  (port "L" - (nat-sugar-type (int-lit 8)))
                  (port "R" + (nat-sugar-type (int-lit 8))))))
            (module "Buffer" (exports "Buffer")
              (reveal "T" (process
                (chp
                  (loop
                    (seq
                      (var-decl "x" (nat-sugar-type (int-lit 8)))
                      (recv (ident "L") (ident "x"))
                      (send (ident "R") (ident "x")))))))))))
    (extract-to-lean buffer-sexp "/dev/stdout")
    (newline)
    (display "--- Expected output (for reference) ---") (newline)
    (display (string-append "-- Auto-generated by extract-lean.scm" NL))
    (display (string-append "-- Do not edit." NL))
    (display (string-append "import Cast3.Syntax" NL))
    (display NL)
    (display (string-append "open Cast3" NL))
    (display NL)
    (display "def stdout : Cast3.Cast3File :=") (newline)
    (display "  Cast3File.mk") (newline)
    (display "  [") (newline)
    (display "    (TopLevel.interface_ \"Buffer\"") (newline)
    (display "    []") (newline)
    (display "    [(Decl.typeOpaque \"Buffer\" ...)])") (newline)
    (display "  , ...") (newline)
    (display "  ]") (newline)))


;; ============================================================
;; Per-subcell decomposition: extract one Lean file per subcell
;; + a wiring topology file
;; ============================================================
;;
;; For designs with subcells, instead of one monolithic Lean file,
;; emit:
;;   Generated/<Design>_<Subcell>_CHP.lean  — CHP body per subcell
;;   Generated/<Design>_Wiring.lean         — channel topology
;;
;; Main entry point:
;;   (extract-decomposed elab-sexp design-name output-dir)
;;
;; elab-sexp: the flat-design from (elaborate ...)
;; design-name: e.g., "Pipeline"
;; output-dir: e.g., "cast3/formal/Cast3/Generated"

(define (extract-decomposed elab-sexp file-sexp design-name output-dir)
  (if (not (and (pair? elab-sexp) (eq? (car elab-sexp) 'flat-design)))
      (error "extract-decomposed: expected flat-design"))

  ;; Find the top-level process (the one with subcells)
  (let* ((procs (cdr elab-sexp))
         (top-proc (find-proc-with-subcells procs))
         (leaf-procs (filter-leaf-procs procs)))

    (if (not top-proc)
        ;; No subcells — fall back to monolithic extraction
        (begin
          (display (string-append "extract-decomposed: " design-name
                                  " has no subcells, using monolithic extraction" NL))
          (extract-to-lean file-sexp
                           (string-append output-dir "/" design-name "_CHP.lean")))

        ;; Has subcells — decompose
        (let* ((subcells-block (find-block 'subcells (cddddr top-proc)))
               (items (if subcells-block (cdr subcells-block) '()))
               (channels (filter-by-tag 'chan-decl items))
               (instances (filter-by-tag 'instance items))
               (top-ports (cdr (cadddr top-proc))))

          ;; 1. Extract each leaf process that has a CHP body
          (for-each
           (lambda (proc)
             (let* ((mod-name (cadr proc))
                    (out-path (string-append output-dir "/"
                                             design-name "_" mod-name "_CHP.lean"))
                    (lean-name (string-append design-name "_" mod-name "_CHP"))
                    (chp-block (find-block 'chp (cddddr proc)))
                    (ports-clause (cadddr proc)))
               (if chp-block
                   (emit-subcell-chp-file lean-name mod-name
                                          ports-clause chp-block out-path))))
           leaf-procs)

          ;; 2. Also extract CHP bodies found in the file-sexp for subcell modules
          ;; (modules that appear in the parse tree but not in the flat-design
          ;;  because they're generic)
          (if (and (pair? file-sexp) (eq? (car file-sexp) 'cast3-file))
              (for-each
               (lambda (inst)
                 (let* ((inst-name (cadr inst))
                        (mod-name (get-source-module-name inst))
                        (out-path (string-append output-dir "/"
                                                 design-name "_" inst-name "_CHP.lean"))
                        (lean-name (string-append design-name "_" inst-name "_CHP"))
                        ;; Find the module in the parse tree
                        (mod-sexp (find-module-in-file mod-name file-sexp))
                        ;; Get the process body from reveal
                        (reveal (if mod-sexp (find-reveal mod-sexp) #f))
                        (chp-stmts (if reveal (find-chp-in-reveal reveal) #f))
                        ;; Get port info from the instance's process type
                        (proc-type (caddr inst))
                        (inst-ports (if (and (pair? proc-type)
                                             (eq? (car proc-type) 'process-type))
                                        (cdr proc-type) '())))
                   (if chp-stmts
                       (emit-subcell-chp-file lean-name inst-name
                                              `(ports ,@inst-ports)
                                              `(chp ,@chp-stmts)
                                              out-path))))
               instances))

          ;; 3. Emit wiring topology
          (let ((wiring-path (string-append output-dir "/"
                                            design-name "_Wiring.lean")))
            (emit-wiring-file design-name top-ports channels instances wiring-path))))))


;; Find the first process with a subcells block
(define (find-proc-with-subcells procs)
  (cond
   ((null? procs) #f)
   ((and (pair? (car procs))
         (eq? (car (car procs)) 'process)
         (find-block 'subcells (cddddr (car procs))))
    (car procs))
   (else (find-proc-with-subcells (cdr procs)))))

;; Find processes with CHP but no subcells (leaf processes)
(define (filter-leaf-procs procs)
  (filter (lambda (p)
            (and (pair? p) (eq? (car p) 'process)
                 (find-block 'chp (cddddr p))
                 (not (find-block 'subcells (cddddr p)))))
          procs))

;; Find a block by tag in a list of blocks
(define (find-block tag blocks)
  (cond
   ((null? blocks) #f)
   ((and (pair? (car blocks)) (eq? (car (car blocks)) tag))
    (car blocks))
   (else (find-block tag (cdr blocks)))))

;; Filter items by tag
(define (filter-by-tag tag items)
  (filter (lambda (x) (and (pair? x) (eq? (car x) tag))) items))

;; Get module name from instance's source-type
(define (get-source-module-name inst)
  (let loop ((xs (cdr inst)))
    (cond ((null? xs) (cadr inst))  ;; fallback: instance name
          ((and (pair? (car xs))
                (eq? (car (car xs)) 'source-type))
           (let ((src (cadr (car xs))))
             (if (and (pair? src) (eq? (car src) 'qualified-type))
                 (cadr src)  ;; interface name
                 (cadr inst))))
          (else (loop (cdr xs))))))

;; Find a module by name in a cast3-file S-expression
(define (find-module-in-file mod-name file-sexp)
  (let loop ((decls (cdr file-sexp)))
    (cond
     ((null? decls) #f)
     ((and (pair? (car decls))
           (memq (car (car decls)) '(module generic-module))
           (equal? (cadr (car decls)) mod-name))
      (car decls))
     (else (loop (cdr decls))))))

;; Find a reveal in a module declaration
(define (find-reveal mod-sexp)
  (let loop ((items (cddr mod-sexp)))
    (cond
     ((null? items) #f)
     ((and (pair? (car items)) (eq? (car (car items)) 'reveal))
      (car items))
     (else (loop (cdr items))))))

;; Find CHP statements in a reveal body
(define (find-chp-in-reveal reveal)
  ;; reveal: (reveal "T" (process (chp stmts...)))
  (let ((body (caddr reveal)))
    (if (and (pair? body) (eq? (car body) 'process))
        (let loop ((blocks (cdr body)))
          (cond
           ((null? blocks) #f)
           ((and (pair? (car blocks)) (eq? (car (car blocks)) 'chp))
            (cdr (car blocks)))  ;; return the stmt list
           (else (loop (cdr blocks)))))
        #f)))


;; ============================================================
;; Emit a per-subcell CHP Lean file
;; ============================================================

(define (emit-subcell-chp-file lean-name subcell-name ports-clause chp-block out-path)
  (let* ((ports (if (and (pair? ports-clause) (eq? (car ports-clause) 'ports))
                    (cdr ports-clause) '()))
         (stmts (cdr chp-block))
         ;; Emit ports as Lean list of PortDecl
         (ports-lean (emit-lean-list ports emit-port-decl-parens))
         ;; Emit CHP statements as Lean list of Stmt
         (stmts-lean (emit-lean-list stmts emit-stmt-parens))
         (content
          (string-append
           "-- Auto-generated by extract-lean.scm (decomposed)" NL
           "-- Subcell: " subcell-name NL
           "-- Do not edit." NL
           "import Cast3.Syntax" NL
           NL
           "open Cast3" NL
           NL
           "namespace " lean-name NL
           NL
           "/-- Ports of subcell " subcell-name " -/" NL
           "def ports : List PortDecl :=" NL
           "  " ports-lean NL
           NL
           "/-- CHP body of subcell " subcell-name " -/" NL
           "def chp : List Stmt :=" NL
           "  " stmts-lean NL
           NL
           "end " lean-name NL)))
    (call-with-output-file out-path
      (lambda (port) (display content port)))
    (display (string-append "Wrote " out-path NL))))


;; ============================================================
;; Emit the wiring topology Lean file
;; ============================================================

(define (emit-wiring-file design-name top-ports channels instances out-path)
  (let* ((lean-name (string-append design-name "_Wiring"))
         ;; Build channel declarations
         (chan-decls
          (apply string-append
                 (map (lambda (ch)
                        (let ((name (cadr ch))
                              (ty (caddr ch)))
                          (string-append
                           "    { name := " (lean-string name)
                           ", ty := " (emit-type-expr-parens ty) " }," NL)))
                      channels)))
         ;; Build connection list from instances
         (connections
          (apply string-append
                 (apply append
                        (map (lambda (inst)
                               (emit-instance-connections inst))
                             instances))))
         ;; Build top-level port list
         (top-port-lean
          (apply string-append
                 (map (lambda (p)
                        (if (and (pair? p) (eq? (car p) 'port))
                            (string-append
                             "    " (emit-port-decl-parens p) "," NL)
                            ""))
                      top-ports)))
         ;; Assemble the file
         (content
          (string-append
           "-- Auto-generated by extract-lean.scm (decomposed)" NL
           "-- Wiring topology for " design-name NL
           "-- Do not edit." NL
           "import Cast3.Syntax" NL
           NL
           "open Cast3" NL
           NL
           "namespace " lean-name NL
           NL
           "/-- Channel declaration: name + type -/" NL
           "structure ChannelDecl where" NL
           "  name : String" NL
           "  ty   : TypeExpr" NL
           "  deriving Repr" NL
           NL
           "/-- Connection: subcell instance × port name × channel/port name -/" NL
           "structure Connection where" NL
           "  subcell  : String" NL
           "  port     : String" NL
           "  channel  : String" NL
           "  deriving Repr" NL
           NL
           "/-- Top-level ports of " design-name " -/" NL
           "def topPorts : List PortDecl :=" NL
           "  [" NL top-port-lean "  ]" NL
           NL
           "/-- Internal channels -/" NL
           "def channels : List ChannelDecl :=" NL
           "  [" NL chan-decls "  ]" NL
           NL
           "/-- Wiring: which subcell port connects to which channel -/" NL
           "def connections : List Connection :=" NL
           "  [" NL connections "  ]" NL
           NL
           "end " lean-name NL)))
    (call-with-output-file out-path
      (lambda (port) (display content port)))
    (display (string-append "Wrote " out-path NL))))

;; Emit connections for one instance: zip ports with bindings
(define (emit-instance-connections inst)
  (let* ((inst-name (cadr inst))
         (proc-type (caddr inst))
         (bindings-clause (car (cddddr inst)))
         (bindings (cdr bindings-clause))
         (ports (if (and (pair? proc-type) (eq? (car proc-type) 'process-type))
                    (cdr proc-type) '())))
    (let loop ((ps ports) (bs bindings) (acc '()))
      (if (or (null? ps) (null? bs))
          (reverse acc)
          (let* ((port (car ps))
                 (binding (car bs))
                 (port-name (if (and (pair? port) (eq? (car port) 'port))
                                (cadr port) "?"))
                 (bind-name (if (and (pair? binding) (eq? (car binding) 'ident))
                                (cadr binding) "?")))
            (loop (cdr ps) (cdr bs)
                  (cons (string-append
                         "    { subcell := " (lean-string inst-name)
                         ", port := " (lean-string port-name)
                         ", channel := " (lean-string bind-name) " }," NL)
                        acc)))))))

;; ============================================================
;; Abstraction extraction: (abstraction ...) → Lean file
;; ============================================================

;; Map a CAST-3 type to a Lean type name (for alpha/gamma signatures).
(define (sexp-type-to-lean ty)
  (cond
    ((and (pair? ty) (eq? (car ty) 'bits-type))
     (let ((w (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                  (cadr (cadr ty)) (cadr ty))))
       (if (number? w)
           (string-append "(Fin " (number->string (expt 2 w)) ")")
           "Nat")))
    ((and (pair? ty) (eq? (car ty) 'nat-unbounded)) "Nat")
    ((and (pair? ty) (eq? (car ty) 'int-unbounded)) "Int")
    ((and (pair? ty) (eq? (car ty) 'bool-type)) "Bool")
    (else "Nat")))

;; Get modulus for a Fin type (0 if unbounded).
(define (sexp-type-mod ty)
  (cond
    ((and (pair? ty) (eq? (car ty) 'bits-type))
     (let ((w (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                  (cadr (cadr ty)) (cadr ty))))
       (if (number? w) (expt 2 w) 0)))
    (else 0)))

;; Translate simple alpha/gamma bodies to Lean expressions.
;; Pattern: (assign (ident "func") (ident "param")) → identity/truncation
(define (emit-abs-body fn par par-ty ret-ty body)
  (let ((pm (sexp-type-mod par-ty)) (rm (sexp-type-mod ret-ty)))
    (if (and (pair? body) (eq? (car body) 'assign)
             (pair? (cadr body)) (eq? (car (cadr body)) 'ident)
             (string=? (cadr (cadr body)) fn)
             (pair? (caddr body)) (eq? (car (caddr body)) 'ident)
             (string=? (cadr (caddr body)) par))
        (cond
          ((and (> pm 0) (= rm 0)) (string-append par ".val"))
          ((and (= pm 0) (> rm 0))
           (string-append "\u27E8" par " % " (number->string rm)
                          ", Nat.mod_lt " par " (by omega)\u27E9"))
          (else par))
        (string-append "sorry /- TODO: non-trivial CHP body -/"))))

;; Emit a Lean file for one (abstraction ...) S-expression.
(define (emit-abstraction-lean abs out-path)
  (let* ((cty (cadr abs)) (aty (caddr abs))
         (ac (cadddr abs)) (gc (car (cddddr abs)))
         (an (cadr ac)) (af (caddr ac)) (ar (cadddr ac))
         (ab (if (> (length ac) 4) (car (cddddr ac)) #f))
         (gn (cadr gc)) (gf (caddr gc)) (gr (cadddr gc))
         (gb (if (> (length gc) 4) (car (cddddr gc)) #f))
         (ap (if (and (pair? (cdr af)) (pair? (cadr af)))
                 (cadr (cadr af)) "c"))
         (apt (if (and (pair? (cdr af)) (pair? (cadr af))
                       (> (length (cadr af)) 3))
                  (cadddr (cadr af)) '(nat-unbounded)))
         (gp (if (and (pair? (cdr gf)) (pair? (cadr gf)))
                 (cadr (cadr gf)) "a"))
         (gpt (if (and (pair? (cdr gf)) (pair? (cadr gf))
                       (> (length (cadr gf)) 3))
                  (cadddr (cadr gf)) '(nat-unbounded)))
         (cl (sexp-type-to-lean apt))
         (al (sexp-type-to-lean ar))
         (ale (if ab (emit-abs-body an ap apt ar ab) "sorry"))
         (gle (if gb (emit-abs-body gn gp gpt gr gb) "sorry"))
         (mn (string-append cty "_to_" aty))
         (cm (sexp-type-mod apt))
         (nl "")) (newline)
    (call-with-output-file out-path
      (lambda (p)
        (display (string-append
          "/-" nl "  Generated by CAST-3 extract-lean.scm" nl
          "  Abstraction: " cty " -> " aty nl "-/" nl
          "import Cast3.Proofs.GaloisConnection" nl nl
          "namespace Cast3.Generated." mn nl nl
          "open Cast3.Proofs.GaloisConnection" nl nl
          "def " an " (" ap " : " cl ") : " al " := " ale nl nl
          "def " gn " (" gp " : " al ") : " cl " := " gle nl nl
          (if (> cm 0)
              (string-append
                "def galois : BoundedGaloisInsertion " cl " " al " where" nl
                "  alpha := " an nl "  gamma := " gn nl
                "  inRange := fun a => a < " (number->string cm) nl
                "  insertion := by" nl
                "    intro a h" nl
                "    simp [" an ", " gn "]" nl
                "    exact Nat.mod_eq_of_lt h" nl)
              (string-append
                "def galois : GaloisInsertion " cl " " al " where" nl
                "  alpha := " an nl "  gamma := " gn nl
                "  insertion := by" nl
                "    intro a; simp [" an ", " gn "]" nl))
          nl "end Cast3.Generated." mn nl) p)))
    (display (string-append "Wrote: " out-path "")) (newline)))

;; ============================================================
;; Executable Lean step function generation
;; ============================================================
;;
;; Given an elaborated CHP process, emit a Lean `step` function
;; that computes one loop iteration as a pure state transition.
;;
;; Input:  a flat-design process with CHP body
;; Output: Lean file with State/Inputs/Outputs structures + step function

;; Emit a Lean expression from a CHP expression S-expression.
;; Unlike emit-expr (which produces Lean AST constructors),
;; this produces EXECUTABLE Lean code.
(define (lean-exec-expr sexp vars)
  (cond
    ((number? sexp) (number->string sexp))
    ((boolean? sexp) (if sexp "true" "false"))
    ((string? sexp) (string-append "\"" sexp "\""))

    ((not (pair? sexp)) (symbol->string sexp))

    ((eq? (car sexp) 'int-lit) (number->string (cadr sexp)))
    ((eq? (car sexp) 'hex-lit) (number->string (cadr sexp)))
    ((eq? (car sexp) 'bool-lit) (if (cadr sexp) "true" "false"))

    ((eq? (car sexp) 'ident)
     (let ((name (cadr sexp)))
       ;; Check if it's a state var or an input port
       (if (member name vars)
           (string-append "s." (lean-ident name))
           (lean-ident name))))

    ;; Binary ops
    ((eq? (car sexp) 'add)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " + " (lean-exec-expr (caddr sexp) vars) ")"))
    ((eq? (car sexp) 'sub)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " - " (lean-exec-expr (caddr sexp) vars) ")"))
    ((eq? (car sexp) 'mul)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " * " (lean-exec-expr (caddr sexp) vars) ")"))
    ((eq? (car sexp) 'div)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " / " (lean-exec-expr (caddr sexp) vars) ")"))
    ((eq? (car sexp) 'mod)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " % " (lean-exec-expr (caddr sexp) vars) ")"))
    ((eq? (car sexp) 'eq)
     (string-append "(if " (lean-exec-expr (cadr sexp) vars)
                    " == " (lean-exec-expr (caddr sexp) vars)
                    " then 1 else 0)"))
    ((eq? (car sexp) 'ne)
     (string-append "(if " (lean-exec-expr (cadr sexp) vars)
                    " != " (lean-exec-expr (caddr sexp) vars)
                    " then 1 else 0)"))
    ((eq? (car sexp) 'lt)
     (string-append "(if " (lean-exec-expr (cadr sexp) vars)
                    " < " (lean-exec-expr (caddr sexp) vars)
                    " then 1 else 0)"))
    ((eq? (car sexp) 'gt)
     (string-append "(if " (lean-exec-expr (cadr sexp) vars)
                    " > " (lean-exec-expr (caddr sexp) vars)
                    " then 1 else 0)"))
    ((eq? (car sexp) 'le)
     (string-append "(if " (lean-exec-expr (cadr sexp) vars)
                    " <= " (lean-exec-expr (caddr sexp) vars)
                    " then 1 else 0)"))
    ((eq? (car sexp) 'ge)
     (string-append "(if " (lean-exec-expr (cadr sexp) vars)
                    " >= " (lean-exec-expr (caddr sexp) vars)
                    " then 1 else 0)"))

    ;; Bitwise
    ((eq? (car sexp) 'bit-and)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " &&& " (lean-exec-expr (caddr sexp) vars) ")"))
    ((eq? (car sexp) 'bit-or)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " ||| " (lean-exec-expr (caddr sexp) vars) ")"))
    ((eq? (car sexp) 'xor)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " ^^^ " (lean-exec-expr (caddr sexp) vars) ")"))

    ;; Shifts
    ((or (eq? (car sexp) 'lshift) (eq? (car sexp) 'rshift))
     (let ((op (if (eq? (car sexp) 'lshift) "<<<" ">>>")))
       (string-append "(" (lean-exec-expr (cadr sexp) vars)
                      " " op " " (lean-exec-expr (caddr sexp) vars) ")")))

    ;; Unary
    ((eq? (car sexp) 'neg)
     (string-append "(- " (lean-exec-expr (cadr sexp) vars) ")"))
    ((eq? (car sexp) 'not)
     (string-append "(if " (lean-exec-expr (cadr sexp) vars)
                    " == 0 then 1 else 0)"))

    ;; Array access
    ((eq? (car sexp) 'array-access)
     (string-append "(" (lean-exec-expr (cadr sexp) vars)
                    " " (lean-exec-expr (caddr sexp) vars) ")"))

    ;; Bit range
    ((eq? (car sexp) 'bit-range)
     (string-append "(extractBits " (lean-exec-expr (cadr sexp) vars)
                    " " (lean-exec-expr (caddr sexp) vars)
                    " " (lean-exec-expr (cadddr sexp) vars) ")"))

    ;; Procedure call
    ((eq? (car sexp) 'call)
     (let ((name (cadr sexp))
           (args (cddr sexp)))
       (string-append "(" (lean-ident name) " "
                      (string-join-sep (map (lambda (a) (lean-exec-expr a vars)) args) " ")
                      ")")))

    ;; Fallback
    (else (string-append "sorry /- " (symbol->string (car sexp)) " -/"))))

;; Convert a CHP name to a valid Lean identifier
(define (lean-ident name)
  (let loop ((chars (string->list name)) (acc '()))
    (if (null? chars)
        (list->string (reverse acc))
        (let ((c (car chars)))
          (loop (cdr chars)
                (cons (if (or (char=? c #\-) (char=? c #\space)) #\_ c)
                      acc))))))

;; Join strings with separator
(define (string-join-sep strs sep)
  (if (null? strs) ""
      (let loop ((rest (cdr strs)) (acc (car strs)))
        (if (null? rest) acc
            (loop (cdr rest) (string-append acc sep (car rest)))))))

;; Extract variable declarations from a CHP body's seq
(define (extract-var-decls stmts)
  (let loop ((ss stmts) (vars '()))
    (if (null? ss) (reverse vars)
        (let ((s (car ss)))
          (if (and (pair? s) (memq (car s) '(var-decl var-decl-init)))
              (loop (cdr ss) (cons (cadr s) vars))
              (loop (cdr ss) vars))))))

;; Extract the loop body from a CHP body
;; Walks through seq/chp-block/loop to find the innermost loop body
(define (extract-loop-body sexp)
  (cond
    ((not (pair? sexp)) #f)
    ((eq? (car sexp) 'loop) (cadr sexp))
    ((eq? (car sexp) 'seq)
     (let loop ((items (cdr sexp)))
       (if (null? items) #f
           (or (extract-loop-body (car items))
               (loop (cdr items))))))
    ((eq? (car sexp) 'chp-block) (extract-loop-body (cadr sexp)))
    (else #f)))

;; Emit a Lean step function for a single CHP process.
;; proc is (process "name" "type" (ports ...) (chp body))
(define (emit-step-function proc out-path)
  (let* ((mod-name (cadr proc))
         (proc-type (caddr proc))
         (ports-clause (list-ref proc 3))
         (chp-block (list-ref proc 4))
         (chp-body (cadr chp-block))  ; skip 'chp tag
         ;; Separate input/output ports
         (all-ports (if (and (pair? ports-clause) (eq? (car ports-clause) 'ports))
                        (cdr ports-clause) '()))
         (in-ports (filter (lambda (p) (and (pair? p)
                                            (eq? (car p) 'port)
                                            (eq? (caddr p) '-)))
                           all-ports))
         (out-ports (filter (lambda (p) (and (pair? p)
                                             (eq? (car p) 'port)
                                             (eq? (caddr p) '+)))
                            all-ports))
         ;; Extract variable names
         (var-names (extract-var-decls (if (eq? (car chp-body) 'seq) (cdr chp-body) (list chp-body))))
         ;; Find the loop body
         (loop-body (extract-loop-body chp-body))
         (nl (string (integer->char 10))))

    (call-with-output-file out-path
      (lambda (p)
        (display (string-append
          "/-" nl
          "  Generated by CAST-3 extract-lean.scm" nl
          "  Process: " mod-name nl
          "  Step function: one iteration of the main CHP loop" nl
          "-/" nl nl
          "namespace Cast3.Generated." mod-name "_Step" nl nl

          "-- State: local variables" nl
          "structure State where" nl
          (apply string-append
            (map (lambda (v) (string-append "  " (lean-ident v) " : Nat := 0" nl))
                 var-names))
          nl

          "-- Inputs: one field per input port" nl
          "structure Inputs where" nl
          (apply string-append
            (map (lambda (p) (string-append "  " (lean-ident (cadr p)) " : Nat := 0" nl))
                 in-ports))
          nl

          "-- Outputs: one field per output port" nl
          "structure Outputs where" nl
          (apply string-append
            (map (lambda (p) (string-append "  " (lean-ident (cadr p)) " : Nat := 0" nl))
                 out-ports))
          nl

          "-- Step function: one loop iteration" nl
          "def step (s : State) (inp : Inputs) : State × Outputs :=" nl
          (if loop-body
              (emit-step-body loop-body var-names in-ports out-ports)
              (string-append "  sorry -- no loop body found" nl))
          nl
          "end Cast3.Generated." mod-name "_Step" nl)
          p)))))

;; Emit the body of the step function from a CHP loop body
(define (emit-step-body body var-names in-ports out-ports)
  (let* ((nl (string (integer->char 10)))
         (in-names (map cadr in-ports))
         (out-names (map cadr out-ports))
         (all-vars (append var-names in-names))
         ;; Collect let-bindings from the body
         (bindings (emit-step-stmts body all-vars in-names out-names "  ")))
    (string-append bindings
                   "  ({ " (string-join-sep
                             (map (lambda (v) (string-append (lean-ident v) " := " (lean-ident v)))
                                  var-names) ", ")
                   " }," nl
                   "   { " (string-join-sep
                             (map (lambda (v) (string-append (lean-ident v) " := " (lean-ident v) "_out"))
                                  out-names) ", ")
                   " })" nl)))

;; Emit let-bindings for CHP statements
(define (emit-step-stmts sexp vars in-names out-names indent)
  (let ((nl (string (integer->char 10))))
    (cond
      ((not (pair? sexp)) "")

      ;; Sequential: process each statement in order
      ((eq? (car sexp) 'seq)
       (apply string-append
         (map (lambda (s) (emit-step-stmts s vars in-names out-names indent))
              (cdr sexp))))

      ;; Receive: bind the variable to the input
      ((eq? (car sexp) 'recv)
       (let ((port-name (cadr (cadr sexp)))
             (var-name (cadr (caddr sexp))))
         (string-append indent "let " (lean-ident var-name)
                        " := inp." (lean-ident port-name) nl)))

      ;; Send: bind an output variable
      ((eq? (car sexp) 'send)
       (let ((port-name (cadr (cadr sexp)))
             (val-expr (caddr sexp)))
         (string-append indent "let " (lean-ident port-name) "_out"
                        " := " (lean-exec-expr val-expr vars) nl)))

      ;; Assignment: rebind the variable
      ((eq? (car sexp) 'assign)
       (let ((lhs (cadr sexp))
             (rhs (caddr sexp)))
         (if (and (pair? lhs) (eq? (car lhs) 'ident))
             (string-append indent "let " (lean-ident (cadr lhs))
                            " := " (lean-exec-expr rhs vars) nl)
             ;; Array assignment or complex lvalue
             (string-append indent "-- complex assign: " (symbol->string (car lhs)) nl))))

      ;; Selection: if-then-else
      ((or (eq? (car sexp) 'sel) (eq? (car sexp) 'det-sel))
       (let ((guards (cdr sexp)))
         (emit-step-guards guards vars in-names out-names indent)))

      ;; Simple-if
      ((eq? (car sexp) 'simple-if)
       (let ((guards (cdr sexp)))
         (emit-step-guards guards vars in-names out-names indent)))

      ;; Skip, var-decl: no-op
      ((memq (car sexp) '(skip var-decl var-decl-init ghost-var-decl ghost-var-decl-init))
       "")

      ;; Loop inside the body (nested): recurse into body
      ((eq? (car sexp) 'loop)
       (string-append indent "-- nested loop (flattened)" nl
                      (emit-step-stmts (cadr sexp) vars in-names out-names indent)))

      ;; Parallel composition: emit branches sequentially
      ;; (safe for independent assignments; for par with communication,
      ;; the sequential order is a valid interleaving)
      ((eq? (car sexp) 'par)
       (string-append indent "-- par (emitted sequentially)" nl
         (apply string-append
           (map (lambda (s) (emit-step-stmts s vars in-names out-names indent))
                (cdr sexp)))))

      ;; Ghost statements: skip in step function
      ((memq (car sexp) '(ghost-assign ghost-var-decl ghost-var-decl-init pragma))
       "")

      ;; Selection wrapper
      ((eq? (car sexp) 'chp-block)
       (emit-step-stmts (cadr sexp) vars in-names out-names indent))

      ;; Default
      (else (string-append indent "-- " (symbol->string (car sexp)) " (unhandled)" nl)))))

;; Emit if-then-else chain from guards
(define (emit-step-guards guards vars in-names out-names indent)
  (let ((nl (string (integer->char 10))))
    (if (null? guards) ""
        (let* ((g (car guards))
               (is-else (or (eq? (car g) 'else-guard)
                            (and (eq? (car g) 'guard)
                                 (pair? (cadr g))
                                 (eq? (car (cadr g)) 'bool-lit)
                                 (cadr (cadr g)))))
               (guard-expr (if is-else #f (cadr g)))
               (body (if is-else
                         (if (eq? (car g) 'else-guard) (cdr g) (cddr g))
                         (cddr g)))
               (rest (cdr guards)))
          (if is-else
              (apply string-append
                (map (lambda (s) (emit-step-stmts s vars in-names out-names indent)) body))
              (string-append
                indent "-- guard: " (if guard-expr
                                         (lean-exec-expr guard-expr vars)
                                         "else") nl
                (apply string-append
                  (map (lambda (s) (emit-step-stmts s vars in-names out-names (string-append indent "  "))) body))
                (emit-step-guards rest vars in-names out-names indent)))))))

;; Top-level: extract step function from a flat-design
(define (extract-step-functions design dir)
  (let ((procs (filter (lambda (item) (and (pair? item) (eq? (car item) 'process)))
                       (cdr design))))
    (map (lambda (proc)
           (let* ((name (cadr proc))
                  (out-path (string-append dir "/" name "_Step.lean")))
             (emit-step-function proc out-path)
             (display (string-append "Wrote step function: " out-path)) (newline)
             out-path))
         procs)))

;; Scan S-expression tree for (abstraction ...) nodes, emit Lean for each.
(define (extract-abstractions-lean sexp dir)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'abstraction)
     (let ((f (string-append dir "/" (cadr sexp) "_to_" (caddr sexp) ".lean")))
       (emit-abstraction-lean sexp f) (list f)))
    (else
     (let lp ((xs (cdr sexp)) (acc '()))
       (if (null? xs) acc
           (lp (cdr xs) (append acc (extract-abstractions-lean (car xs) dir))))))))
