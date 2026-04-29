;; cast3c-generics.scm — generic instantiation for cast3c
;;
;; Expands (generic-interface ...) + (generic-module ...) + (interface-inst ...)
;; into concrete (interface ...) + (module ...) pairs.
;;
;; Parser output has the shape:
;;
;;   (cast3-file
;;     (generic-interface "G" (params (param-nat "W")) body...)
;;     (generic-module    "G" (params (param-nat "W")) (exports "G") body...)
;;     (interface-inst    "G8" "G" (actuals (int-lit 8))))
;;
;; After expansion:
;;
;;   (cast3-file
;;     (interface "G8" <body with W->8>)
;;     (module    "G8" (exports "G8") <body with W->8>))
;;
;; Substitution handles four kinds of formal parameters per FCSP/M3:
;;   param-nat   — value substitution: (ident "W") -> (int-lit N)
;;   param-int   — same
;;   param-bool  — bool-lit substitution
;;   param-interface — qualified substitution:
;;       (qualified-type "Types" "elem") -> body of Types.elem
;;       (qualified      "Types" "CONST") -> value of Types.CONST
;;
;; Memoization: two interface-inst declarations with the same
;; (generic, actuals) share one concrete module.  Later call sites
;; dedupe by instance name.
;;
;; See cast3/elaborate/src/generics.scm for the reference (full FCSP)
;; implementation.  This one sticks to what cast3c needs for the
;; generic test battery and the FP library.

;; ===================================================================
;; Registry
;; ===================================================================

;; Alist name -> (generic-interface ...) or (generic-module ...) sexp.
;; Both kinds live in the same registry, keyed by name.  Each name may
;; have an interface entry *and* a module entry (looked up separately).
(define *cast3c-generic-interfaces* '())
(define *cast3c-generic-modules*    '())

;; Alist name -> (interface ...) sexp.  Populated on the way through
;; so that (qualified-type "Types" "elem") can resolve "Types".
(define *cast3c-generic-ifaces* '())

(define (cast3c-generics-reset!)
  (set! *cast3c-generic-interfaces* '())
  (set! *cast3c-generic-modules*    '())
  (set! *cast3c-generic-ifaces*     '())
  (set! *cast3c-generic-memo*       '()))

(define (cast3c-register-generic-interface! sexp)
  (set! *cast3c-generic-interfaces*
        (cons (cons (cadr sexp) sexp) *cast3c-generic-interfaces*)))

(define (cast3c-register-generic-module! sexp)
  (set! *cast3c-generic-modules*
        (cons (cons (cadr sexp) sexp) *cast3c-generic-modules*)))

(define (cast3c-register-iface! sexp)
  ;; sexp is (interface "Name" body...)
  (set! *cast3c-generic-ifaces*
        (cons (cons (cadr sexp) sexp) *cast3c-generic-ifaces*)))

(define (cast3c-lookup-generic-interface name)
  (let ((p (assoc name *cast3c-generic-interfaces*)))
    (if p (cdr p) #f)))

(define (cast3c-lookup-generic-module name)
  (let ((p (assoc name *cast3c-generic-modules*)))
    (if p (cdr p) #f)))

(define (cast3c-lookup-iface name)
  (let ((p (assoc name *cast3c-generic-ifaces*)))
    (if p (cdr p) #f)))

;; ===================================================================
;; Memoization
;; ===================================================================
;;
;; Key: (generic-name . evaluated-actuals-list)
;; Value: the concrete name of the already-instantiated module

(define *cast3c-generic-memo* '())

(define (cast3c-memo-key gen-name actual-vals)
  (cons gen-name actual-vals))

(define (cast3c-memo-lookup gen-name actual-vals)
  (let ((p (assoc (cast3c-memo-key gen-name actual-vals)
                  *cast3c-generic-memo*)))
    (if p (cdr p) #f)))

(define (cast3c-memo-store! gen-name actual-vals concrete-name)
  (set! *cast3c-generic-memo*
        (cons (cons (cast3c-memo-key gen-name actual-vals) concrete-name)
              *cast3c-generic-memo*)))

;; ===================================================================
;; Actual-value evaluation
;; ===================================================================
;;
;; Raw actuals come from the parser as sexps.  We need scheme-level
;; values for the memo key and for value-param substitution.

(define (cast3c-eval-actual actual)
  ;; (int-lit N) -> N
  ;; (bool-lit b) -> b
  ;; (ident "Name") -> "Name" (interface-param reference)
  ;; N (number)    -> N
  ;; Otherwise    -> actual (leave as sexp)
  (cond
   ((number? actual) actual)
   ((boolean? actual) actual)
   ((not (pair? actual)) actual)
   ((eq? (car actual) 'int-lit) (cadr actual))
   ((eq? (car actual) 'bool-lit) (cadr actual))
   ((eq? (car actual) 'ident) (cadr actual))
   (else actual)))

;; ===================================================================
;; Constant folding
;; ===================================================================
;;
;; After value substitution, expressions like (add (int-lit 8)
;; (int-lit 23)) should fold to (int-lit 31) so that types such as
;; (bits-type (add ...)) reduce to (bits-type (int-lit N)) which
;; cast3c-adapter recognizes.  We fold the arithmetic ops likely to
;; appear in type parameters: add, sub, mul, div, lshift, rshift,
;; bit-and, bit-or.

(define (cast3c-fold-constants expr)
  (cond
   ((not (pair? expr)) expr)
   (else
    (let ((folded (map cast3c-fold-constants expr)))
      (cast3c-fold-op folded)))))

(define (cast3c-fold-op expr)
  ;; Assumes children are already folded.
  (let ((op  (car expr))
        (rest (cdr expr))
        (lit? (lambda (x) (and (pair? x) (eq? (car x) 'int-lit)))))
    (cond
     ;; Binary arithmetic where both sides are int-lit
     ((and (memq op '(add sub mul div mod lshift rshift bit-and bit-or bit-xor))
           (= (length rest) 2)
           (lit? (car rest)) (lit? (cadr rest)))
      (let ((a (cadar rest)) (b (cadadr rest)))
        (list 'int-lit (case op
                         ((add)      (+ a b))
                         ((sub)      (- a b))
                         ((mul)      (* a b))
                         ((div)      (if (= b 0) 0 (quotient a b)))
                         ((mod)      (if (= b 0) 0 (remainder a b)))
                         ((lshift)   (* a (expt 2 b)))
                         ((rshift)   (quotient a (expt 2 b)))
                         ((bit-and)  (bitwise-and a b))
                         ((bit-or)   (bitwise-ior a b))
                         ((bit-xor)  (bitwise-xor a b))))))
     (else expr))))

;; ===================================================================
;; Substitution
;; ===================================================================
;;
;; value-subst: alist formal-name -> (int-lit N) or (bool-lit b)
;; iface-subst: alist formal-name -> (interface "Actual" body...)
;;
;; Walk sexp and replace:
;;   (ident "W")                 -> (int-lit N) if "W" is a value formal
;;   (named-type "W")            -> (int-lit N) if "W" is a value formal
;;   (qualified-type "I" "t")    -> body of type-def "t" in interface iface-subst["I"]
;;   (qualified      "I" "c")    -> body of const-def "c" in interface iface-subst["I"]

(define (cast3c-subst-sexp sexp value-subst iface-subst)
  (cond
   ((not (pair? sexp)) sexp)

   ;; (ident "X")
   ((and (eq? (car sexp) 'ident) (string? (cadr sexp)))
    (let ((p (assoc (cadr sexp) value-subst)))
      (if p (cdr p) sexp)))

   ;; (named-type "X") — rare: value-formal used as a type position.
   ;; We conservatively do nothing here; value types use (ident ...).
   ((eq? (car sexp) 'named-type)
    (let ((p (assoc (cadr sexp) value-subst)))
      (if p (cdr p) sexp)))

   ;; (qualified-type "I" "t")
   ((eq? (car sexp) 'qualified-type)
    (let* ((intf-name (cadr sexp))
           (member    (caddr sexp))
           (actual    (assoc intf-name iface-subst)))
      (if actual
          (or (cast3c-iface-type-body (cdr actual) member)
              sexp)
          sexp)))

   ;; (qualified "I" "c")
   ((eq? (car sexp) 'qualified)
    (let* ((intf-name (cadr sexp))
           (member    (caddr sexp))
           (actual    (assoc intf-name iface-subst)))
      (if actual
          (or (cast3c-iface-const-value (cdr actual) member)
              sexp)
          sexp)))

   ;; Recurse
   (else
    (map (lambda (x) (cast3c-subst-sexp x value-subst iface-subst)) sexp))))

;; Find (type-def "name" body) in an (interface "I" ... (type-def ...) ...) sexp.
;; Returns body or #f.  type-opaque is also recognized.
(define (cast3c-iface-type-body iface-sexp name)
  (let loop ((rest (cddr iface-sexp)))   ;; skip 'interface and intf-name
    (cond
     ((null? rest) #f)
     ((and (pair? (car rest))
           (memq (car (car rest)) '(type-def type-opaque))
           (equal? (cadr (car rest)) name))
      (caddr (car rest)))
     (else (loop (cdr rest))))))

;; Find (const-def "name" body) in an interface and return body.
(define (cast3c-iface-const-value iface-sexp name)
  (let loop ((rest (cddr iface-sexp)))
    (cond
     ((null? rest) #f)
     ((and (pair? (car rest))
           (eq? (car (car rest)) 'const-def)
           (equal? (cadr (car rest)) name))
      (caddr (car rest)))
     (else (loop (cdr rest))))))

;; ===================================================================
;; Instantiation
;; ===================================================================
;;
;; (cast3c-instantiate-generic-interface gen-sexp concrete-name actuals)
;; returns (interface concrete-name body-with-subs...)
;;
;; gen-sexp: (generic-interface "G" (params param...) decl...)
;; concrete-name: "G8"
;; actuals: list of raw actual sexps

(define (cast3c-instantiate-generic-interface gen-sexp concrete-name actuals)
  (let* ((formals (cdr (caddr gen-sexp)))   ;; skip 'params tag
         (body    (cdddr gen-sexp))
         (substs  (cast3c-build-substs formals actuals))
         (value-subst (car substs))
         (iface-subst (cdr substs))
         (new-body (map (lambda (item)
                          (cast3c-fold-constants
                           (cast3c-subst-sexp item value-subst iface-subst)))
                        body)))
    (cons 'interface (cons concrete-name new-body))))

(define (cast3c-instantiate-generic-module gen-sexp concrete-name actuals)
  ;; generic-module shape: (generic-module "G" (params param...) (exports "G") body...)
  ;; Note: exports name must be rewritten to concrete-name so the resulting
  ;; module references its companion concrete interface.
  (let* ((formals   (cdr (caddr gen-sexp)))
         (after-params (cdddr gen-sexp))
         ;; Replace (exports "G") with (exports concrete-name) if present
         (body (map (lambda (item)
                      (if (and (pair? item)
                               (eq? (car item) 'exports))
                          (list 'exports concrete-name)
                          item))
                    after-params))
         (substs  (cast3c-build-substs formals actuals))
         (value-subst (car substs))
         (iface-subst (cdr substs))
         (new-body (map (lambda (item)
                          (cast3c-fold-constants
                           (cast3c-subst-sexp item value-subst iface-subst)))
                        body)))
    (cons 'module (cons concrete-name new-body))))

;; Build the value and interface substitution environments from parallel
;; formals / actuals lists.  Returns (value-subst . iface-subst).
(define (cast3c-build-substs formals actuals)
  (if (not (= (length formals) (length actuals)))
      (error (string-append
              "cast3c-generics: formal/actual count mismatch: "
              (number->string (length formals)) " vs "
              (number->string (length actuals)))))
  (let loop ((fs formals) (as actuals)
             (vs '())     (is '()))
    (cond
     ((null? fs) (cons (reverse vs) (reverse is)))
     (else
      (let* ((formal (car fs))
             (kind   (car formal))
             (name   (cadr formal))
             (actual (car as)))
        (case kind
          ((param-nat param-int)
           (let ((val (cast3c-eval-actual actual)))
             (loop (cdr fs) (cdr as)
                   (cons (cons name (list 'int-lit val)) vs)
                   is)))
          ((param-bool)
           (let ((val (cast3c-eval-actual actual)))
             (loop (cdr fs) (cdr as)
                   (cons (cons name (list 'bool-lit val)) vs)
                   is)))
          ((param-interface)
           ;; actual is (ident "IfaceName") or a string
           (let* ((iname (cast3c-eval-actual actual))
                  (iface (cast3c-lookup-iface iname)))
             (if (not iface)
                 (error (string-append
                         "cast3c-generics: interface '" iname
                         "' not found for formal '" name "'")))
             (loop (cdr fs) (cdr as)
                   vs
                   (cons (cons name iface) is))))
          (else
           (error (string-append
                   "cast3c-generics: unknown formal kind: "
                   (symbol->string kind))))))))))

;; ===================================================================
;; Top-level expansion
;; ===================================================================
;;
;; (cast3c-expand-generics file-sexp) -> file-sexp
;;
;; Walk a (cast3-file ...) and return a new one with:
;;   - generic-* declarations removed (kept in registries)
;;   - interface-inst declarations replaced by concrete interface + module
;;   - all other declarations passed through unchanged
;;
;; The actuals of an interface-inst may reference concrete interfaces
;; defined in the same file, so we make two passes: one to register,
;; one to instantiate.

(define (cast3c-expand-generics file-sexp)
  (if (not (and (pair? file-sexp) (eq? (car file-sexp) 'cast3-file)))
      file-sexp
      (let ((decls (cdr file-sexp)))
        ;; Reset registries to avoid cross-file contamination
        (cast3c-generics-reset!)

        ;; Pass 1: register generic-* and concrete interfaces
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((generic-interface)
                  (cast3c-register-generic-interface! decl))
                 ((generic-module)
                  (cast3c-register-generic-module! decl))
                 ((interface)
                  (cast3c-register-iface! decl))
                 (else #f))))
         decls)

        ;; Pass 2: walk decls, expanding interface-inst in place
        (let ((out '()))
          (for-each
           (lambda (decl)
             (cond
              ;; Drop generic-* — now in the registry
              ((and (pair? decl)
                    (memq (car decl) '(generic-interface generic-module)))
               #f)
              ;; Expand interface-inst
              ((and (pair? decl) (eq? (car decl) 'interface-inst))
               (let ((expanded (cast3c-expand-inst decl)))
                 (set! out (append (reverse expanded) out))))
              ;; Pass through everything else
              (else
               (set! out (cons decl out)))))
           decls)
          (cons 'cast3-file (reverse out))))))

;; Expand a single interface-inst.  Returns a list of 0, 1 or 2
;; declarations:
;;   [(interface N ...)] if only a generic-interface exists
;;   [(module    N ...)] if only a generic-module exists
;;   [(interface N ...) (module N ...)] if both exist
;; Registers the resulting interface (if any) so that later inst's can
;; reference it as an interface-param actual.

(define (cast3c-expand-inst inst-sexp)
  ;; Handle two formats:
  ;; Old: (interface-inst "Name" "Generic" (actuals ...))
  ;; New: (interface-inst "Name" (instantiated-type (ident "Generic") (actuals ...)))
  (let* ((concrete-name (cadr inst-sexp))
         (raw-gen       (caddr inst-sexp))
         (gen-name      (cond
                         ((string? raw-gen) raw-gen)
                         ((and (pair? raw-gen)
                               (eq? (car raw-gen) 'instantiated-type)
                               (pair? (cadr raw-gen))
                               (eq? (car (cadr raw-gen)) 'ident))
                          (cadr (cadr raw-gen)))
                         (else (error "cast3c-expand-inst: unexpected generic format: " raw-gen))))
         (actuals-clause (cond
                          ;; Old format: 4th element is (actuals ...)
                          ((and (> (length inst-sexp) 3)
                                (pair? (cadddr inst-sexp))
                                (eq? (car (cadddr inst-sexp)) 'actuals))
                           (cadddr inst-sexp))
                          ;; New format: actuals inside instantiated-type
                          ((and (pair? raw-gen)
                                (eq? (car raw-gen) 'instantiated-type)
                                (> (length raw-gen) 2))
                           (caddr raw-gen))
                          (else '(actuals))))
         (actuals       (cdr actuals-clause))   ;; skip 'actuals tag
         (actual-vals   (map cast3c-eval-actual actuals))
         (memo          (cast3c-memo-lookup gen-name actual-vals)))
    (if memo
        ;; Already instantiated under another name.  Re-emit aliases
        ;; under the new concrete-name so subcell bindings still resolve.
        (cast3c-emit-alias memo concrete-name gen-name actuals)
        (begin
          (cast3c-memo-store! gen-name actual-vals concrete-name)
          (let* ((gi (cast3c-lookup-generic-interface gen-name))
                 (gm (cast3c-lookup-generic-module    gen-name))
                 (inst-intf (if gi
                                (cast3c-instantiate-generic-interface
                                 gi concrete-name actuals)
                                #f))
                 (inst-mod  (if gm
                                (cast3c-instantiate-generic-module
                                 gm concrete-name actuals)
                                #f)))
            (if (not (or inst-intf inst-mod))
                (error (string-append
                        "cast3c-generics: generic '" gen-name
                        "' not found for interface-inst '"
                        concrete-name "'")))
            ;; Register the concrete interface so qualified refs resolve
            (if inst-intf (cast3c-register-iface! inst-intf))
            (cond
             ((and inst-intf inst-mod) (list inst-intf inst-mod))
             (inst-intf                (list inst-intf))
             (else                     (list inst-mod))))))))

;; If the same generic has already been instantiated under another
;; name, emit the new instance by re-instantiating (still cheap) rather
;; than by aliasing M3 modules, which the downstream compile flow is
;; not set up to share.  Simpler and correct.
(define (cast3c-emit-alias prior-concrete-name new-concrete-name gen-name actuals)
  (let* ((gi (cast3c-lookup-generic-interface gen-name))
         (gm (cast3c-lookup-generic-module    gen-name))
         (inst-intf (if gi (cast3c-instantiate-generic-interface
                            gi new-concrete-name actuals) #f))
         (inst-mod  (if gm (cast3c-instantiate-generic-module
                            gm new-concrete-name actuals) #f)))
    (if inst-intf (cast3c-register-iface! inst-intf))
    (cond
     ((and inst-intf inst-mod) (list inst-intf inst-mod))
     (inst-intf                (list inst-intf))
     (else                     (list inst-mod)))))

(display "cast3c-generics.scm loaded.") (newline)
