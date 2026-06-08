; elab-resolve.scm — Type and expression resolution
; Depends on: elab-util.scm, elab-const.scm, types.scm, env.scm

;; ===================================================================
;; 0. S-expression node accessors
;; ===================================================================
;;
;; Defined in cast3-accessors.scm (loaded before this file).
;; See cast3-accessors.scm for: sexp-tag, node-tag, node-arg1/2/3/4,
;; node-children, node-rest3, get-def-name, get-def-body, get-id-name,
;; get-range-lo, get-range-hi, and all type predicates.

;; ===================================================================
;; Import validation for types in CHP var1 declarations.
;; Walks a type expression and checks that any qualified name (I.T)
;; references an imported interface.  Does NOT resolve the type.
;; ===================================================================
(define (check-type-imports! texpr env)
  (if (not (pair? texpr)) #f
      (let ((tag (car texpr)))
        (cond
         ((eq? tag 'member-access)
          (let* ((base (member-access-base texpr))
                 (intf-key (sexp-name base))
                 (member (member-access-field texpr)))
            ;; Delegate to check-qualified-import! which demand-loads.
            (check-qualified-import! env intf-key member)))
         ((eq? tag 'qualified-type)
          (let* ((intf-name (sexp-name (qualified-type-intf texpr)))
                 (member (sexp-name (qualified-type-name texpr))))
            (check-qualified-import! env intf-name member)))
         ;; Recurse into compound types
         ((memq tag '(array-type channel-type set-type))
          (for-each (lambda (child)
                      (if (pair? child) (check-type-imports! child env)))
                    (cdr texpr)))
         ((eq? tag 'record-type)
          (for-each (lambda (f)
                      (if (and (pair? f) (eq? (car f) 'field))
                          (check-type-imports! (field-type f) env)))
                    (cdr texpr)))))))

;; ===================================================================
;; Import guard for qualified names
;; ===================================================================
;;
;; Every qualified name A.B requires that A is explicitly imported
;; in the current compilation unit.  No implicit imports.

(define (check-qualified-import! env intf-name member-name)
  (if (not (env-unit-has-import? env intf-name))
      ;; Not explicitly imported in this unit.  Try demand-loading
      ;; the interface file before erroring.  This handles cross-file
      ;; qualified references in interfaces (e.g., port ChanTypes.color)
      ;; where the import is in the module, not the interface.
      (let* ((name-str (if (symbol? intf-name) (symbol->string intf-name)
                           intf-name))
             (root-env (let walk ((e env))
                         (if (env-parent e) (walk (env-parent e)) e)))
             (loaded (resolve-import-name! name-str root-env)))
        (if loaded
            ;; Successfully loaded — import into current env so
            ;; subsequent lookups find it.
            (let ((ir (env-lookup root-env intf-name)))
              (if (and ir (interface-record? ir))
                  (env-import! env ir)))
            (elab-error (string-append
             "Semantic error: interface '"
             (if (symbol? intf-name) (symbol->string intf-name) intf-name)
             "' not imported. Cannot access '"
             (if (symbol? intf-name) (symbol->string intf-name) intf-name) "."
             (if (symbol? member-name) (symbol->string member-name) member-name)
             "'."))))))

;; ===================================================================
;; Type resolver — concretize type expressions
;; ===================================================================
;;
;; Resolves type expressions into concrete types:
;;   (integer #f #f 8 ())          → (integer #f #f 8 ())
;;   (integer #f #f (id W) ())    → (integer #f #f 8 ()) if W=8 in env
;;   (named-type "T")              → looked up from env
;;   (id T)                        → looked up from env
;;   (member-access (id I) T)      → looked up from env

(define (resolve-type texpr env)
  (cond
   ((not (pair? texpr)) texpr)
   (else
    (let ((tag (sexp-tag texpr)))
      (case tag
        ((boolean)  texpr)
        ((string)   texpr)

        ((integer)
         ;; All integer types: evaluate width and range expressions
         (let* ((branded (integer-type-const? texpr))
                (signed (integer-type-signed? texpr))
                (width (integer-type-width texpr))
                (ranges (integer-type-interval texpr))
                (w (if (or (number? width) (null? width)) width
                       (eval-const width env)))
                (resolved-ranges
                 (if (null? ranges)
                     '()
                     (let ((lo (eval-const (car ranges) env))
                           (hi (eval-const (cadr ranges) env)))
                       (if (and (number? lo) (number? hi) (> lo hi))
                           (begin
                             (elab-error (string-append
                              "Type error: empty subrange ["
                              (number->string lo) ".." (number->string hi) "] (lo > hi)."))
                             (list lo hi))
                           (list lo hi))))))
           (make-integer branded signed w resolved-ranges)))

        ((record-type)
         `(record-type ,@(map (lambda (f)
                                (if (and (pair? f) (eq? (sexp-tag f) 'field))
                                    `(field ,(field-name f)
                                            ,(resolve-type (field-type f) env))
                                    f))
                              (cdr texpr))))

        ((enum-type) texpr)

        ((set-type)
         `(set-type ,(resolve-type (set-type-base-type texpr) env)))

        ((subrange-type)
         (let ((lo (eval-const (cadr texpr) env))
               (hi (eval-const (caddr texpr) env)))
           `(subrange-type ,lo ,hi)))

        ((array-type)
         ;; Array: (array-type index-type element-type)
         (let ((idx (resolve-type (cadr texpr) env))
               (elem (resolve-type (caddr texpr) env)))
           `(array-type ,idx ,elem)))

        ;; Open array: (open-array-type element-type)
        ;; Only legal in procedure parameters and ghost variables.
        ;; Not legal in channel types, port types, or variable declarations
        ;; (those must be fixed-width/packable).
        ((open-array-type)
         `(open-array-type ,(resolve-type (open-array-type-elem texpr) env)))

        ((channel-type)
         ;; Untyped channel: (channel-type) with no data type — defer
         ;; inference to subcells type checking, which infers from
         ;; connected port types.
         (if (null? (cdr texpr))
             texpr  ;; pass through untyped; inferred later
             ;; Validate channel data type is not open array
             (let ((data-type (resolve-type (channel-type-data-type texpr) env)))
               (if (and (pair? data-type) (eq? (car data-type) 'open-array-type))
                   (elab-error "Type error: channel data type must be fixed-width. Open arrays are not allowed in channel types."))
               `(channel-type ,data-type))))

        ((process-type)
         ;; process-type children are (port ...) or (strap-port ...).
         ;; Resolve port/strap types.
         `(process-type ,@(map (lambda (p)
                                 (cond
                                  ((and (pair? p) (eq? (sexp-tag p) 'port))
                                   `(port ,(port-def-name p) ,(port-def-direction p)
                                          ,(resolve-type (port-def-type-expr p) env)))
                                  ((and (pair? p) (eq? (sexp-tag p) 'strap-port))
                                   `(strap-port ,(cadr p) ,(caddr p)
                                                ,(resolve-type (cadddr p) env)))
                                  ((and (pair? p) (eq? (sexp-tag p) 'strap-port-array))
                                   p)  ;; pass through for now
                                  (else p)))
                               (cdr texpr))))

        ;; Nil type: zero-width (synchronization-only channels)
        ((nil-type) texpr)

        ;; Shared type: resolve the inner data type
        ((shared-type)
         `(shared-type ,(resolve-type (cadr texpr) env)))

        ((represents-type)
         (make-represents-type (resolve-type (represents-type-abs texpr) env)
                               (represents-type-encoding texpr)))

        ((named-type)
         (let ((v (env-lookup env (sexp-name (named-type-name texpr)))))
           (cond
            ((not v) texpr)
            ;; If it resolves to a type-def, extract the type
            ((and (pair? v) (eq? (sexp-tag v) 'type-def))
             (resolve-type (get-def-body v) env))
            ;; If it resolves to a type-opaque, keep as process-type
            ((and (pair? v) (eq? (sexp-tag v) 'type-opaque))
             (resolve-type (get-def-body v) env))
            ;; If it's already a concrete type, return it
            ((and (pair? v) (concrete-type? v)) v)
            (else texpr))))

        ((qualified-type)
         (let* ((intf-name (sexp-name (qualified-type-intf texpr)))
                (member (sexp-name (qualified-type-name texpr))))
           (check-qualified-import! env intf-name member)
           (let ((v (env-lookup-qualified env intf-name member)))
           (cond
            ((not v)
             ;; Check whether the interface is imported at all
             (let ((ir (env-lookup-import env intf-name)))
               (cond
                ((not ir)
                 (elab-error (string-append
                  "Semantic error: interface '" (symbol->string intf-name)
                  "' not imported. Cannot access '" (symbol->string intf-name) "." (symbol->string member) "'.")))
                ((and (interface-record? ir)
                      (not (interface-record-lookup ir member)))
                 (elab-error (string-append
                  "Semantic error: '" (symbol->string member) "' is not exported by interface '"
                  (symbol->string intf-name) "'.")))
                (else texpr))))
            ((and (pair? v) (eq? (sexp-tag v) 'type-def))
             (resolve-type (get-def-body v) env))
            ((and (pair? v) (eq? (sexp-tag v) 'type-opaque))
             (resolve-type (get-def-body v) env))
            ((and (pair? v) (concrete-type? v)) v)
            (else texpr)))))

        ;; New: (id name) — same as old (named-type "T")
        ((id)
         (let* ((raw-name (id-name texpr))
                (key (if (symbol? raw-name) raw-name (string->symbol raw-name)))
                (v (env-lookup env key)))
           (cond
            ((not v) texpr)
            ((and (pair? v) (eq? (sexp-tag v) 'type-def))
             (resolve-type (get-def-body v) env))
            ((and (pair? v) (eq? (sexp-tag v) 'type-opaque))
             (resolve-type (get-def-body v) env))
            ;; Module used as type — error
            ((and (pair? v) (eq? (sexp-tag v) 'module))
             (elab-error (string-append
              "Type error: '" (symbol->string key) "' is a module, not a type."))
             texpr)
            ;; Interface-record bare (without .T) — error
            ((interface-record? v)
             (elab-error (string-append
              "Type error: '" (symbol->string key)
              "' is an interface, not a type. "
              "Use '" (symbol->string key) ".T' to refer to a type."))
             texpr)
            ((and (pair? v) (concrete-type? v)) v)
            (else texpr))))

        ;; New: (member-access (id I) field) — same as old (qualified-type "I" "T")
        ;; Also handles T.value where T is an enum type, but enum values
        ;; are not types — that's a semantic error caught here.
        ((member-access)
         (let* ((base (member-access-base texpr))
                (raw-member (member-access-field texpr))
                (member (if (string? raw-member) (string->symbol raw-member) raw-member))
                (intf-key (sexp-name base))
                (intf-name (sexp-name base)))
           ;; Check if base names an enum type (not valid in type context)
           (let ((direct (env-lookup env intf-key)))
             (if (and direct (pair? direct) (eq? (car direct) 'type-def)
                      (pair? (type-def-type direct)) (eq? (car (type-def-type direct)) 'enum-type))
                 (begin
                   (elab-error (string-append
                    "Type error: '" (symbol->string intf-name) "." (symbol->string member)
                    "' is an enum value, not a type."))
                   texpr)
                 ;; Not an enum — qualified interface lookup
                 (begin
                   (if (not direct)
                       (check-qualified-import! env intf-name member))
                   (let ((v (env-lookup-qualified env intf-name member)))
                     (cond
                      ((not v)
                       ;; Check if the interface exists but the member isn't found
                       (let ((ir (or direct
                                     (env-lookup-import env intf-name))))
                         (cond
                          ((not ir)
                           (elab-error (string-append
                            "Semantic error: interface '" (symbol->string intf-name)
                            "' not imported. Cannot access '" (symbol->string intf-name) "." (symbol->string member) "'."))
                           texpr)
                          ((and (interface-record? ir)
                                (not (interface-record-lookup ir member)))
                           (elab-error (string-append
                            "Semantic error: '" (symbol->string member) "' is not exported by interface '"
                            (symbol->string intf-name) "'."))
                           texpr)
                          (else texpr))))
                      ((and (pair? v) (eq? (sexp-tag v) 'type-def))
                       (resolve-type (get-def-body v) env))
                      ((and (pair? v) (eq? (sexp-tag v) 'type-opaque))
                       (resolve-type (get-def-body v) env))
                      (else texpr))))))))

        ;; inst-qualified-type / inst-type: Interface(params).T
        ;; Parser emits (inst-type "Intf" (actuals ...) "TypeName")
        ;; for the qualified_name production G(args).T.
        ((inst-qualified-type inst-type)
         ;; (inst-type "Intf" (actuals ...) "TypeName")
         ;; Instantiate the generic interface with actuals, then look up type
         (let* ((intf-name (sexp-name (cadr texpr)))
                (actuals-sexp (caddr texpr))
                (type-name (sexp-name (cadddr texpr))))
           (check-qualified-import! env intf-name type-name)
           ;; First try direct qualified lookup (works if already instantiated)
           (let ((v (env-lookup-qualified env intf-name type-name)))
             (if v (resolve-type v env)
                 ;; Not found: try to instantiate the generic on-the-fly.
                 ;; Look up the generic interface and its formals.
                 (let ((generic (or (env-lookup env
                                      (string->symbol (string-append "generic-interface:" (symbol->string intf-name))))
                                    (env-lookup env intf-name))))
                   (if (and generic (pair? generic)
                            (eq? (sexp-tag generic) 'generic-interface))
                       ;; Instantiate generic, look up the type member
                       (let* ((params-clause (generic-interface-params-clause generic))
                              (formals (cdr params-clause))
                              (raw-actuals (cdr actuals-sexp))
                              (evaled-actuals (map (lambda (a) (eval-const a env))
                                                   raw-actuals))
                              (subst-env (make-env env)))
                         ;; Bind each formal to its actual
                         (for-each
                          (lambda (formal actual)
                            (let ((kind (car formal))
                                  (name (cadr formal)))
                              (case kind
                                ((param-interface)
                                 (if (interface-record? actual)
                                     (env-import! subst-env actual name)
                                     (let ((ir (env-lookup env (sexp-name actual))))
                                       (if (and ir (interface-record? ir))
                                           (env-import! subst-env ir name)
                                           (env-bind! subst-env name actual)))))
                                (else (env-bind! subst-env name actual)))))
                          formals evaled-actuals)
                         ;; Resolve the generic body and look up the type
                         (let* ((body (generic-interface-body generic))
                                (resolved-body (resolve-generic-body body subst-env))
                                ;; Find the type member in the resolved body
                                (found-type
                                 (let find-loop ((items resolved-body))
                                   (cond
                                    ((null? items) #f)
                                    ((and (pair? (car items))
                                          (memq (caar items) '(type-def type-opaque))
                                          (eq? (sexp-name (cadr (car items))) (sexp-name type-name)))
                                     (type-def-type (car items)))
                                    (else (find-loop (cdr items)))))))
                           (if found-type
                               (resolve-type found-type subst-env)
                               texpr)))
                       texpr))))))

        ;; instantiated-type: Foo(args) used as a type (no .T member access)
        ;; Parser emits (instantiated-type "Intf" (actuals ...))
        ;; Treated as the instantiated generic interface itself — typically
        ;; used as an interface-param actual, not directly as a concrete type.
        ((instantiated-type)
         (let* ((base (instantiated-type-base texpr))
                (actuals-sexp (instantiated-type-actuals-clause texpr)))
           ;; If base is a member-access (Foo.T), return as-is —
           ;; subcells instances need the named reference for topology.
           (if (and (pair? base) (eq? (car base) 'member-access))
               texpr
               ;; Simple instantiation: Foo(args)
               (let ((intf-key (sexp-name base)))
                 (let ((ir (env-lookup env intf-key)))
                   (if (and ir (interface-record? ir))
                       ir   ;; return the interface record
                       texpr))))))

        ;; Value that's been substituted (a raw number) — return as-is
        (else
         (if (number? texpr) texpr texpr)))))))

;; Resolve types in a (formals (formal name dir type [default]) ...) clause
;; Also validates: only - (input) formals may have defaults.
(define (resolve-formals formals-clause env)
  (if (and (pair? formals-clause) (eq? (car formals-clause) 'formals))
      `(formals
        ,@(map (lambda (f)
                 (if (and (pair? f) (eq? (sexp-tag f) 'formal))
                     (let* ((name (sexp-name (formal-name f)))
                            (dir (formal-direction f))
                            (ty (formal-type f))
                            (has-default (> (length f) 4))
                            (resolved-ty (resolve-type ty env)))
                       ;; Reject defaults on output/inout formals
                       (if (and has-default (not (eq? dir '-)))
                           (elab-error (string-append
                            "Semantic error: default parameter values are only "
                            "allowed on input (-) formals, not on '"
                            (symbol->string name) "' (direction "
                            (symbol->string dir) ").")))
                       (if has-default
                           `(formal ,name ,dir ,resolved-ty
                                    ,(resolve-expr (formal-default f) env))
                           `(formal ,name ,dir ,resolved-ty)))
                     f))
               (cdr formals-clause)))
      formals-clause))


;; ===================================================================
;; Expression concretizer — resolve idents and types in CHP exprs
;; ===================================================================

(define (resolve-expr expr env)
  (cond
   ((not (pair? expr)) expr)
   (else
    (let ((tag (sexp-tag expr)))
      (case tag
        ;; Ident — try to resolve if it's a const
        ((id)
         (let* ((raw-name (id-name expr))
                (key (if (symbol? raw-name) raw-name (string->symbol raw-name)))
                (v (env-lookup env key)))
           (cond
            ((not v) expr)
            ((number? v) v)
            ((boolean? v) v)
            ;; Set-literal bound directly
            ((and (pair? v) (eq? (sexp-tag v) 'set-literal)) v)
            ((and (pair? v) (eq? (sexp-tag v) 'const-def))
             (let ((cv (eval-const (const-def-expr v) env)))
               (cond ((number? cv) cv)
                     ((boolean? cv) cv)
                     ;; Set-literal: return as-is (used by set-member)
                     ((and (pair? cv) (eq? (sexp-tag cv) 'set-literal)) cv)
                     ;; Raw value might be a set-literal
                     (else (let ((raw (const-def-expr v)))
                             (if (and (pair? raw) (eq? (sexp-tag raw) 'set-literal))
                                 raw
                                 expr))))))
            (else expr))))

        ;; Qualified — resolve const
        ((qualified)
         (let* ((intf-name (sexp-name (cadr expr)))
                (member (sexp-name (caddr expr))))
           (check-qualified-import! env intf-name member)
           (let ((v (env-lookup-qualified env intf-name member)))
           (cond
            ((not v)
             (let ((ir (env-lookup-import env intf-name)))
               (cond
                ((not ir)
                 (elab-error (string-append
                  "Semantic error: interface '" (symbol->string intf-name)
                  "' not imported. Cannot access '" (symbol->string intf-name) "." (symbol->string member) "'.")))
                ((and (interface-record? ir)
                      (not (interface-record-lookup ir member)))
                 (elab-error (string-append
                  "Semantic error: '" (symbol->string member) "' is not exported by interface '"
                  (symbol->string intf-name) "'.")))
                (else expr))))
            ((number? v) v)
            ((boolean? v) v)
            ((and (pair? v) (eq? (sexp-tag v) 'const-def))
             (let ((cv (eval-const (const-def-expr v) env)))
               (cond ((number? cv) cv)
                     ((boolean? cv) cv)
                     (else expr))))
            (else expr)))))

        ;; Set-member: resolve both the test expression and the set reference
        ((set-member)
         (let ((test (resolve-expr (cadr expr) env))
               (set-ref (resolve-expr (caddr expr) env)))
           `(set-member ,test ,set-ref)))

        ;; Type-referencing ops — resolve the type arg
        ((bitsize bytesize number)
         (let ((result (eval-const expr env)))
           (if (number? result) result expr)))

        ;; first/last on enum types: preserve enum type info
        ((first last)
         (let* ((ty (resolve-type (cadr expr) env))
                (result (eval-const expr env)))
           (cond
            ;; Enum type: wrap result in enum-val to preserve type
            ((and (enum-type? ty) (number? result))
             `(enum-val ,ty ,result))
            ((number? result) result)
            (else expr))))

        ((val rep abstract decode)
         ;; Keep structure, resolve sub-expressions
         (map (lambda (x) (resolve-expr x env)) expr))

        ;; CHP statements — recurse
        ((var-decl)
         (let* ((vname (sexp-name (var-decl-name expr)))
                (resolved-ty (resolve-type (var-decl-type expr) env)))
           ;; Ghost-only type enforcement.
           ;; set-type is a runtime type (bitmask) per LRM §5.5,
           ;; NOT ghost-only.  Only ghost_set/ghost_seq/ghost_map
           ;; are ghost-only (LRM §15).
           (if (and (pair? resolved-ty)
                    (or (eq? (car resolved-ty) 'seq-type)
                        (eq? (car resolved-ty) 'map-type)
                        (eq? (car resolved-ty) 'option-type)))
               (elab-error (string-append
                "Semantic error: type '" (cond ((eq? (car resolved-ty) 'seq-type) "seq") ((eq? (car resolved-ty) 'map-type) "map") (else "option"))
                " of ...' may only be used in ghost declarations, not for variable '"
                (symbol->string vname) "'.")))
           `(var-decl ,vname ,resolved-ty)))

        ((var-decl-init)
         (let* ((vname (sexp-name (var-decl-init-name expr)))
                (resolved-ty (resolve-type (var-decl-init-type expr) env)))
           ;; Same: set-type is runtime, not ghost-only.
           (if (and (pair? resolved-ty)
                    (eq? (car resolved-ty) 'seq-type))
               (elab-error (string-append
                "Semantic error: type 'sequence"
                " of ...' may only be used in ghost declarations, not for variable '"
                (symbol->string vname) "'.")))
           `(var-decl-init ,vname
                           ,resolved-ty
                           ,(resolve-expr (var-decl-init-expr expr) env))))

        ;; var1: parser-emitted variable declaration.
        ;; (var1 (decl1 (id name) type-expr [init]))
        ;; Resolve block-scoped type aliases (e.g., (id narrow) →
        ;; (integer #f #f 4 ())).  Full type resolution is deferred to
        ;; cast3-to-csp, but local aliases must be expanded here since
        ;; they're not in the symtab.
        ((var1)
         (let* ((decl (cadr expr))
                (id-node (cadr decl))
                (decl-type (caddr decl))
                (init (if (> (length decl) 3) (cadddr decl) 'none))
                ;; Expand local type aliases: if decl-type is (id name)
                ;; and name resolves to a type-def in env, substitute.
                (alias-resolved
                 (if (id? decl-type)
                     (let* ((key (let ((n (id-name decl-type)))
                                   (if (symbol? n) n (string->symbol n))))
                            (v (env-lookup env key)))
                       (cond
                        ((and v (type-def? v)) (type-def-type v))
                        ((and v (pair? v) (eq? (sexp-tag v) 'type-opaque))
                         (caddr v))
                        ((and v (pair? v) (concrete-type? v)) v)
                        (else decl-type)))
                     decl-type))
                ;; Resolve const refs in type (e.g., bits[W] → bits[16])
                (resolved-type (resolve-type alias-resolved env)))
           (check-type-imports! resolved-type env)
           (list 'var1 (if (eq? init 'none)
                           (list 'decl1 id-node resolved-type)
                           (list 'decl1 id-node resolved-type init)))))

        ;; const-def inside CHP: evaluate at elaboration time, bind read-only
        ;; New format: (const (id name) value) — extract name from (id ...)
        ((const-def const)
         (let* ((raw-name (const-def-name expr))
                (name (if (and (pair? raw-name) (eq? (sexp-tag raw-name) 'id))
                          (cadr raw-name)
                          raw-name))
                (name-key (if (symbol? name) name (string->symbol name)))
                (val (eval-const (const-def-expr expr) env)))
           (env-bind! env name-key `(const-def ,name ,val))
           `(const-def ,name ,val)))

        ((ghost-var-decl)
         `(ghost-var-decl ,(sexp-name (cadr expr)) ,(resolve-type (caddr expr) env)))

        ((ghost-var-decl-init)
         `(ghost-var-decl-init ,(sexp-name (cadr expr))
                               ,(resolve-type (caddr expr) env)
                               ,(resolve-expr (cadddr expr) env)))

        ((assign ghost-assign)
         ;; Check: assignment to const is an error
         (let ((lhs (if (assign? expr) (assign-lhs expr) (ghost-assign-lhs expr))))
           (if (and (pair? lhs) (eq? (sexp-tag lhs) 'id))
               (let* ((raw-n (id-name lhs))
                      (nkey (if (symbol? raw-n) raw-n (string->symbol raw-n)))
                      (v (env-lookup env nkey)))
                 (if (and v (pair? v) (eq? (sexp-tag v) 'const-def))
                     (elab-error (string-append
                      "Semantic error: assignment to constant '"
                      (symbol->string nkey) "'."))))))
         (let ((lhs (if (assign? expr) (assign-lhs expr) (ghost-assign-lhs expr)))
               (rhs (if (assign? expr) (assign-rhs expr) (ghost-assign-rhs expr))))
           `(,tag ,(resolve-expr lhs env)
                  ,(resolve-expr rhs env))))

        ((send)
         `(send ,(resolve-expr (send-port expr) env)
                ,(resolve-expr (send-val expr) env)))

        ((recv)
         `(recv ,(resolve-expr (recv-port expr) env)
                ,(resolve-expr (recv-var expr) env)))

        ((skip abort) expr)

        ;; simple-if: evaluate guard, if true execute body, else skip
        ;; New format: merged into 'if (same handling)
        ((simple-if)
         (let ((guard (resolve-expr (cadr expr) env))
               (body (map (lambda (s) (resolve-expr s env)) (cddr expr))))
           `(simple-if ,guard ,@body)))

        ((assert)
         `(assert ,(resolve-expr (assert-expr expr) env)))

        ((print)
         `(print ,(resolve-expr (print-expr expr) env)))

        ((seq sequence)
         ;; Two-pass: first pre-bind type-defs and const-defs so all
         ;; declarations in the block are mutually visible (LRM §7.1–7.2).
         ;; Then process items left-to-right with the populated env.
         (let ((seq-env (make-env env)))
           ;; Pass 1: pre-bind type-defs and const-defs.
           (for-each
            (lambda (s)
              (cond
               ((and (pair? s) (eq? (sexp-tag s) 'type-def))
                (env-bind! seq-env (sexp-name (type-def-name s)) s))
               ((and (pair? s) (memq (sexp-tag s) '(const-def const)))
                (let* ((raw-name (const-def-name s))
                       (name (if (and (pair? raw-name)
                                      (eq? (sexp-tag raw-name) 'id))
                                 (cadr raw-name) raw-name))
                       (name-key (if (symbol? name) name
                                     (string->symbol name)))
                       (val (eval-const (const-def-expr s) seq-env)))
                  (env-bind! seq-env name-key
                             `(const-def ,name ,val))))))
            (cdr expr))
           ;; Pass 2: resolve all items with the populated env.
           (let loop ((items (cdr expr)) (acc '()))
             (if (null? items)
                 `(,(car expr) ,@(reverse acc))
                 (let ((s (car items)))
                   (loop (cdr items)
                         (cons (resolve-expr s seq-env) acc)))))))

        ((par parallel)
         `(,(car expr) ,@(map (lambda (s) (resolve-expr s env)) (cdr expr))))

        ;; sel: nondeterministic (:), det-sel: deterministic ([]),
        ;; ndet-sel: explicit nondeterministic (legacy)
        ;; New format: if (deterministic), nondet-if (nondeterministic)
        ((sel det-sel ndet-sel if nondet-if)
         `(,(car expr) ,@(map (lambda (g)
                                (cond
                                  ((memq (sexp-tag g) '(else-guard else))
                                   ;; else: emit cspc (else body...)
                                   `(else ,@(map (lambda (s) (resolve-expr s env))
                                                 (cdr g))))
                                  ((memq (sexp-tag g) '(repl-det-guard repl-nondet-guard
                                                        repl-if repl-nondet-if))
                                   ;; Replicated guard: resolve range and inner guard
                                   (let* ((var-name (sexp-name (cadr g)))
                                          (var-key  (sexp-name (cadr g)))
                                          (range-expr (caddr g))
                                          (inner-guard (cadddr g))
                                          (loop-env (make-env env)))
                                     (env-bind! loop-env var-key `(loop-var ,var-name))
                                     `(,(sexp-tag g) ,var-name
                                       (range ,(resolve-expr (cadr range-expr) env)
                                              ,(resolve-expr (caddr range-expr) env))
                                       ,(if (memq (sexp-tag inner-guard) '(else-guard else))
                                            `(else ,@(map (lambda (s) (resolve-expr s loop-env))
                                                          (cdr inner-guard)))
                                            ;; guard pair (guard-expr body...)
                                            (cons (resolve-expr (car inner-guard) loop-env)
                                                  (map (lambda (s) (resolve-expr s loop-env))
                                                       (cdr inner-guard)))))))
                                  (else
                                   ;; bare-pair guard (expr body...)
                                   (cons (resolve-expr (car g) env)
                                         (map (lambda (s) (resolve-expr s env))
                                              (cdr g))))))
                              (cdr expr))))

        ;; Replicated selection (standalone statement):
        ;; (repl-sel "i" (range lo hi) guard ...)
        ;; (repl-det-sel "i" (range lo hi) guard ...)
        ;; (repl-nondet-sel "i" (range lo hi) guard ...)
        ;; New format: repl-if, repl-nondet-if
        ;; Range bounds may be runtime expressions — preserve as-is.
        ((repl-sel repl-det-sel repl-nondet-sel repl-if repl-nondet-if)
         (let* ((var-name (sexp-name (cadr expr)))
                (var-key  (sexp-name (cadr expr)))
                (range-expr (caddr expr))
                (template-guards (cdddr expr))
                (loop-env (make-env env)))
           (env-bind! loop-env var-key `(loop-var ,var-name))
           `(,(car expr) ,var-name
             (range ,(resolve-expr (cadr range-expr) env)
                    ,(resolve-expr (caddr range-expr) env))
             ,@(map (lambda (g)
                      (cond
                        ((memq (sexp-tag g) '(else-guard else))
                         `(else ,@(map (lambda (s) (resolve-expr s loop-env))
                                       (cdr g))))
                        (else
                         ;; bare-pair guard (expr body...)
                         (cons (resolve-expr (car g) loop-env)
                               (map (lambda (s) (resolve-expr s loop-env))
                                    (cdr g))))))
                    template-guards))))

        ((do nondet-do)
         ;; do/nondet-do children are guard pairs (COND BODY).
         ;; Resolve condition as expression, body as statement.
         ;; Do NOT restructure — preserve the parser's format.
         (cons (car expr)
               (map (lambda (guard-pair)
                      (cond
                        ((and (pair? guard-pair)
                              (eq? (car guard-pair) #t))
                         ;; Infinite repetition: (#t body)
                         (list #t (resolve-expr (cadr guard-pair) env)))
                        ((and (pair? guard-pair)
                              (memq (car guard-pair) '(else else-guard)))
                         ;; else guard
                         `(else ,@(map (lambda (s) (resolve-expr s env))
                                       (cdr guard-pair))))
                        ((pair? guard-pair)
                         ;; Normal guard: (expr body...)
                         (cons (resolve-expr (car guard-pair) env)
                               (map (lambda (s) (resolve-expr s env))
                                    (cdr guard-pair))))
                        (else guard-pair)))
                    (cdr expr))))

        ;; Elab-loop: In CHP context, this is a RUNTIME counted loop.
        ;; <i:N:body> — N evaluated once at entry, i scoped to body.
        ;; We preserve it as (counted-loop var count body...) for the
        ;; runtime/synthesis backend. Only in subcells context (handled
        ;; separately in resolve-subcells-body) is it unrolled.
        ((elab-loop sequential-loop)
         (let* ((var-name (sexp-name (cadr expr)))
                (var-key  (sexp-name (cadr expr)))
                (range-expr (caddr expr))
                (body-exprs (cdddr expr))
                (lo (eval-const (cadr range-expr) env))
                (hi (eval-const (caddr range-expr) env))
                ;; Resolve the body with loop var in scope
                (loop-env (make-env env)))
           ;; Bind loop var as a named identifier (runtime, not constant)
           (env-bind! loop-env var-key `(loop-var ,var-name))
           (let ((resolved-body (map (lambda (s) (resolve-expr s loop-env))
                                     body-exprs)))
             ;; Compute count: hi - lo + 1 (if constant)
             (let ((count (if (and (number? lo) (number? hi))
                              (+ (- hi lo) 1)
                              `(+ (- ,hi ,lo) 1))))
               `(counted-loop ,var-name
                              ,count
                              ,@resolved-body)))))

        ;; Elab-par-loop: unroll to parallel
        ((elab-par-loop parallel-loop)
         (let* ((var-key  (sexp-name (cadr expr)))
                (range-expr (caddr expr))
                (body-exprs (cdddr expr))
                (lo (eval-const (cadr range-expr) env))
                (hi (eval-const (caddr range-expr) env)))
           (if (and (number? lo) (number? hi))
               `(parallel ,@(let iter ((i lo) (acc '()))
                         (if (> i hi) (reverse acc)
                             (let ((loop-env (make-env env)))
                               (env-bind! loop-env var-key i)
                               (iter (+ i 1)
                                     (append (reverse
                                              (map (lambda (s)
                                                     (resolve-expr s loop-env))
                                                   body-exprs))
                                             acc))))))
               ;; Parallel replication requires constant bounds
               (elab-error (string-append
                "Semantic error: parallel replication (, "
                (symbol->string var-key) " : N : ...) requires a compile-time constant bound, "
                "but the range is not constant.")))))

        ;; Binary ops — recurse on children, try constant folding
        ;; cspc operators: arithmetic, comparison, bitwise, shift, logical
        ((+ * / % ** pow == != < > <= >=
          && || and or xor & | ^
          << >> shl shr)
         (let ((a (resolve-expr (cadr expr) env))
               (b (resolve-expr (caddr expr) env)))
           (let ((av (if (number? a) a #f))
                 (bv (if (number? b) b #f)))
             (if (and av bv)
                 (let ((result (eval-const `(,tag ,av ,bv) env)))
                   (cond ((number? result) result)
                         ((boolean? result) result)
                         (else `(,tag ,a ,b))))
                 `(,tag ,a ,b)))))

        ;; Unary/binary minus — needs special handling since - is both
        ((-)
         (if (null? (cddr expr))
             ;; unary minus
             (let ((a (resolve-expr (cadr expr) env)))
               (if (number? a) (- a) `(- ,a)))
             ;; binary minus
             (let ((a (resolve-expr (cadr expr) env))
                   (b (resolve-expr (caddr expr) env)))
               (if (and (number? a) (number? b))
                   (- a b)
                   `(- ,a ,b)))))

        ;; Unary ops — recurse, try fold
        ;; not (logical/bitwise), pos (+)
        ((not pos)
         (let ((a (resolve-expr (cadr expr) env)))
           (let ((av (if (number? a) a #f)))
             (if av
                 (let ((result (eval-const `(,tag ,av) env)))
                   (cond ((number? result) result)
                         ((boolean? result) result)
                         (else `(,tag ,a))))
                 `(,tag ,a)))))

        ;; Postfix increment/decrement: lvalue must be designator
        ;; Returns old value, mutates the designator at runtime
        ((post-inc post-dec)
         `(,tag ,(resolve-expr (cadr expr) env)))

        ;; Access ops — member-access is overloaded (manual §Qualified Names):
        ;;   Interface.const  →  resolve to the const-def value
        ;;   Interface.type   →  resolve to the type
        ;;   EnumType.value   →  resolve to the ordinal (§2 scoped values)
        ;;   record.field     →  leave as member-access for runtime
        ;; The parser cannot distinguish these; we resolve here by
        ;; checking whether the base is an interface-record or enum type.
        ((member-access)
         (let* ((base (member-access-base expr))
                (raw-field (member-access-field expr))
                (field (if (string? raw-field) (string->symbol raw-field) raw-field))
                (base-key (and (pair? base) (eq? (sexp-tag base) 'id)
                               (id-name base)))
                (base-name (and base-key (symbol->string base-key)))
                (ir (and base-key (env-lookup env base-key))))
           (cond
            ;; Interface-record: qualified access
            ((and ir (interface-record? ir))
             (let ((member (interface-record-lookup ir field)))
               (if member
                   ;; Found: unwrap const-def/type-def to get the value
                   (cond
                     ((and (pair? member) (eq? (car member) 'const-def))
                      (const-def-expr member))   ;; const-def value
                     ((and (pair? member) (eq? (car member) 'type-def))
                      (type-def-type member))   ;; type body
                     ((and (pair? member) (eq? (car member) 'type-opaque))
                      (caddr member))
                     (else member))
                   ;; Member not found — leave as member-access
                   `(member-access ,(resolve-expr base env) ,field))))
            ;; Enum type: T.value — return the represents encoding if a
            ;; _repr type exists, otherwise the ordinal.
            ((and ir (pair? ir) (eq? (car ir) 'type-def)
                  (pair? (type-def-type ir)) (eq? (car (type-def-type ir)) 'enum-type))
             (let* ((enum-ty (type-def-type ir))
                    (vals (enum-type-vals enum-ty))
                    ;; Check for _repr represents type
                    (repr-name (let ((len (string-length base-name)))
                                 (if (and (> len 5)
                                          (string=? (substring base-name (- len 5) len)
                                                    "_enum"))
                                     (string-append (substring base-name 0 (- len 5))
                                                    "_repr")
                                     #f)))
                    (repr-def (and repr-name (env-lookup env (string->symbol repr-name))))
                    (repr-ty (and repr-def (pair? repr-def)
                                  (eq? (car repr-def) 'type-def)
                                  (pair? (type-def-type repr-def))
                                  (eq? (car (type-def-type repr-def)) 'represents-type)
                                  (type-def-type repr-def)))
                    (repr-enc (and repr-ty (>= (length repr-ty) 3)
                                   (represents-type-encoding repr-ty)))
                    (explicit-pairs
                     (and repr-enc (pair? repr-enc)
                          (eq? (car repr-enc) 'encoding-explicit)
                          (cdr repr-enc))))
               (if explicit-pairs
                   (let find-enc ((pairs explicit-pairs))
                     (cond
                      ((null? pairs)
                       (let find ((vs vals) (idx 0))
                         (cond ((null? vs) `(enum-val ,enum-ty 0))
                               ((eq? (sexp-name (car vs)) (sexp-name field)) `(enum-val ,enum-ty ,idx))
                               (else (find (cdr vs) (+ idx 1))))))
                      ((eq? (encoding-pair-member-name (car (car pairs)))
                            (sexp-name field))
                       `(enum-val ,enum-ty ,(cadr (car pairs))))
                      (else (find-enc (cdr pairs)))))
                   (let find ((vs vals) (idx 0))
                     (cond
                      ((null? vs)
                       (elab-error (string-append
                        "Semantic error: '" (symbol->string (sexp-name field)) "' is not a value of enum type '"
                        base-name "'."))
                       `(enum-val ,enum-ty 0))
                      ((eq? (sexp-name (car vs)) (sexp-name field)) `(enum-val ,enum-ty ,idx))
                      (else (find (cdr vs) (+ idx 1))))))))
            ;; Chained access: base is not a simple ident (e.g.,
            ;; MipsTypes.opcode.OP_SUB).  Resolve the base first;
            ;; if it resolves to an enum-type, look up the field.
            ((not base-name)
             (let ((base-val (resolve-expr base env)))
               (if (enum-type? base-val)
                   (let find ((vs (enum-type-vals base-val)) (idx 0))
                     (cond
                      ((null? vs)
                       `(member-access ,base-val ,field))
                      ((eq? (sexp-name (car vs)) (sexp-name field)) `(enum-val ,base-val ,idx))
                      (else (find (cdr vs) (+ idx 1)))))
                   `(member-access ,base-val ,field))))
            ;; Not an interface or enum — runtime record field access
            (else
             `(member-access ,(resolve-expr base env) ,field)))))

        ((array-access)
         `(array-access ,(resolve-expr (array-access-base expr) env)
                        ,(resolve-expr (array-access-index expr) env)))

        ((bits)
         `(bits ,(resolve-expr (cadr expr) env)
                ,(resolve-expr (caddr expr) env)
                ,(resolve-expr (cadddr expr) env)))

        ((probe)
         `(probe ,(resolve-expr (cadr expr) env)))

        ;; nondet: nondeterministic value — leave as symbolic
        ((nondet)
         `(nondet ,(resolve-type (cadr expr) env)))

        ((apply)
         ;; #13: check procedure arg count (with default parameter support)
         ;; Callee is now (id name) instead of a bare string
         (let* ((callee (apply-callee expr))
                (proc-key (cond
                           ((symbol? callee) callee)
                           ((string? callee) (string->symbol callee))
                           ((and (pair? callee) (eq? (sexp-tag callee) 'id))
                            (id-name callee))
                           (else #f)))
                (proc-def (and proc-key (env-lookup env proc-key)))
                (actuals (apply-args expr))
                (n-actuals (length actuals)))
           (if (and proc-def (pair? proc-def) (eq? (sexp-tag proc-def) 'func-def))
               (let* ((formals-clause (func-def-formals proc-def))
                      (formals (if (and (pair? formals-clause)
                                        (eq? (car formals-clause) 'formals))
                                   (cdr formals-clause)
                                   '()))
                      (n-formals (length formals))
                      ;; Count required formals (those without defaults)
                      (n-required (length (filter
                                   (lambda (f) (not (and (pair? f)
                                                         (> (length f) 4))))
                                   formals))))
                 (if (or (< n-actuals n-required) (> n-actuals n-formals))
                     (elab-error (string-append
                      "Semantic error: procedure '" (if proc-key (symbol->string proc-key) "<expr>")
                      "' expects "
                      (if (= n-required n-formals)
                          (number->string n-formals)
                          (string-append (number->string n-required)
                                         " to " (number->string n-formals)))
                      " arguments, got " (number->string n-actuals) ".")))
                 ;; Pad missing args with default expressions
                 (if (< n-actuals n-formals)
                     (let* ((resolved-provided
                             (map (lambda (a) (resolve-expr a env)) actuals))
                            (defaults
                             (let pad ((fs formals) (i 0))
                               (cond
                                 ((null? fs) '())
                                 ((< i n-actuals) (pad (cdr fs) (+ i 1)))
                                 (else
                                  (let ((f (car fs)))
                                    (cons (if (and (pair? f) (> (length f) 4))
                                              (resolve-expr (formal-default f) env)
                                              0)
                                          (pad (cdr fs) (+ i 1)))))))))
                       `(apply ,callee
                               ,@resolved-provided ,@defaults))
                     `(apply ,callee
                             ,@(map (lambda (a) (resolve-expr a env)) actuals))))
               `(apply ,callee
                       ,@(map (lambda (a) (resolve-expr a env)) actuals)))))

        ((call-qualified)
         (let* ((mod-q (call-qualified-module expr))
                (proc-name (call-qualified-proc expr)))
           (check-qualified-import! env mod-q proc-name)
           `(call-qualified ,mod-q ,proc-name
                            ,@(map (lambda (a) (resolve-expr a env))
                                   (call-qualified-args expr)))))

        ((succ pred ord)
         `(,tag ,(resolve-expr (cadr expr) env)))

        ;; Reduce loops
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         (let* ((var-name (sexp-name (cadr expr)))
                (range-expr (caddr expr))
                (body-expr (cadddr expr))
                (lo (eval-const (cadr range-expr) env))
                (hi (eval-const (caddr range-expr) env))
                (op (case tag
                      ((reduce-add) '+)
                      ((reduce-mul) '*)
                      ((reduce-and) '&)
                      ((reduce-or) '|)
                      ((reduce-xor) '^))))
           (if (and (number? lo) (number? hi))
               (let iter ((i lo) (acc #f))
                 (if (> i hi) (if acc acc
                                  ;; Identity elements for empty ranges
                                  (case tag
                                    ((reduce-add) 0)
                                    ((reduce-mul) 1)
                                    ((reduce-and) -1)  ;; all-ones
                                    ((reduce-or)  0)
                                    ((reduce-xor) 0)
                                    (else 0)))
                     (let ((loop-env (make-env env)))
                       (env-bind! loop-env var-name i)
                       (let ((val (resolve-expr body-expr loop-env)))
                         (iter (+ i 1)
                               (if acc `(,op ,acc ,val) val))))))
               expr)))

        ;; M3-style nested block in expression context
        ((block)
         (resolve-chp-item expr env))

        ;; Default — recurse on all children
        (else
         (map (lambda (x) (resolve-expr x env)) expr)))))))


;; ===================================================================
;; Subcells expansion
;; ===================================================================
;;
;; Expands a (subcells ...) block into a list of channel declarations
;; and process instance records. Resolves generic parameters on
;; instances.

(define (expand-subcells subcells-body env global-env)
  ;; subcells-body is the list of statements inside (subcells ...)
  ;; Returns: list of expanded subcell items
  (let loop ((items subcells-body) (acc '()))
    (if (null? items) (reverse acc)
        (let ((item (car items)))
          (if (not (pair? item))
              (loop (cdr items) acc)
              (case (sexp-tag item)
                ((chan-decl)
                 ;; New format: (chan-decl "name" (slack expr))
                 ;; Old format: (chan-decl "name" type-expr [(slack expr)])
                 ;; Channel type is inferred from port connections.
                 (let* ((cname (sexp-name (chan-decl-name item)))
                        (third (chan-decl-type item))
                        (resolved
                         (if (and (pair? third) (eq? (car third) 'slack))
                             ;; New format: slack only
                             (let ((v (eval-const (cadr third) env)))
                               `(chan-decl ,cname
                                           (slack ,(if (number? v) v v))))
                             ;; Old format: type + optional slack
                             (let* ((slack-clause (cdddr item))
                                    (slack-evaled
                                     (if (and (not (null? slack-clause))
                                              (pair? (car slack-clause))
                                              (eq? (caar slack-clause) 'slack))
                                         (let ((v (eval-const (cadr (car slack-clause)) env)))
                                           (list (list 'slack
                                                       (if (number? v) v v))))
                                         '())))
                               (cons 'chan-decl
                                     (cons cname
                                           (cons (resolve-type third env)
                                                 slack-evaled)))))))
                   (loop (cdr items) (cons resolved acc))))

                ((instance new-instance)
                 ;; Parser may emit either:
                 ;;   (instance "name" type (actuals ...) (bindings ...))
                 ;;   (new-instance "name" type (bindings ...))  — no actuals
                 (let* ((inst-name (sexp-name (instance-name item)))
                        (proc-type-expr (instance-proc-type item))
                        (rest (cdddr item))
                        ;; Check if first remaining element is (actuals ...)
                        (has-actuals (and (pair? rest)
                                          (pair? (car rest))
                                          (eq? (car (car rest)) 'actuals)))
                        (actuals-clause (if has-actuals (car rest) '(actuals)))
                        (bindings-clause (if has-actuals
                                             (if (pair? (cdr rest)) (cadr rest)
                                                 '(bindings))
                                             (if (pair? rest) (car rest)
                                                 '(bindings))))
                        ;; Resolve actuals
                        (resolved-actuals
                         (map (lambda (a) (eval-const a env))
                              (cdr actuals-clause)))
                        ;; Resolve bindings
                        (resolved-bindings
                         (map (lambda (b) (resolve-expr b env))
                              (cdr bindings-clause)))
                        ;; Resolve the process type (may be qualified)
                        (resolved-proc-type
                         (resolve-type proc-type-expr env))
                        ;; Extract strap bindings: B's Phase 3 logic splits
                        ;; strap entries from actuals + bindings, leaving
                        ;; real (non-strap) port bindings.
                        (strap-result
                         (extract-strap-from-instance resolved-proc-type
                                                      resolved-actuals
                                                      resolved-bindings
                                                      env))
                        (strap-bindings (car strap-result))
                        (real-bindings (cdr strap-result)))
                   ;; Extract the original interface name for cross-file
                   ;; module body lookup (D's multi-file Phase 1 work).
                   (let ((orig-intf-name
                           (cond
                            ((and (pair? proc-type-expr)
                                  (eq? (sexp-tag proc-type-expr) 'qualified-type))
                             (qualified-type-intf proc-type-expr))
                            ((and (pair? proc-type-expr)
                                  (memq (car proc-type-expr)
                                        '(inst-type inst-qualified-type)))
                             (cadr proc-type-expr))
                            ;; Structured name: (member-access (id Mod) field)
                            ((and (pair? proc-type-expr)
                                  (eq? (sexp-tag proc-type-expr) 'member-access)
                                  (pair? (cadr proc-type-expr))
                                  (eq? (sexp-tag (node-arg1 proc-type-expr)) 'id))
                             (get-id-name (node-arg1 proc-type-expr)))
                            (else #f))))
                   (loop (cdr items)
                         (cons `(instance ,inst-name
                                         ,resolved-proc-type
                                         (actuals ,@resolved-actuals)
                                         (bindings ,@real-bindings)
                                         ,@(if (null? strap-bindings) '()
                                               (list `(strap-bindings
                                                        ,@strap-bindings)))
                                         ,@(if orig-intf-name
                                               (list `(source-intf ,orig-intf-name))
                                               '()))
                               acc))))))

                ((elab-loop sequential-loop)
                 ;; (elab-loop "i" range-expr stmt ...)
                 (let* ((var-key  (sexp-name (cadr item)))
                        (range-expr (caddr item))
                        (body-stmts (cdddr item))
                        (lo (eval-const (cadr range-expr) env))
                        (hi (eval-const (caddr range-expr) env)))
                   (if (and (number? lo) (number? hi))
                       (let iter ((i lo) (inner-acc acc))
                         (if (> i hi)
                             (loop (cdr items) inner-acc)
                             (let ((loop-env (make-env env)))
                               (env-bind! loop-env var-key i)
                               (let ((expanded (expand-subcells body-stmts
                                                                loop-env
                                                                global-env)))
                                 (iter (+ i 1)
                                       (append (reverse expanded) inner-acc))))))
                       (loop (cdr items) (cons item acc)))))

                ((elab-if)
                 ;; (elab-if guard-expr stmt ...)
                 (let* ((guard (eval-const (cadr item) env))
                        (body-stmts (cddr item)))
                   (if guard
                       (let ((expanded (expand-subcells body-stmts env global-env)))
                         (loop (cdr items) (append (reverse expanded) acc)))
                       (loop (cdr items) acc))))

                ((alias)
                 (loop (cdr items) (cons item acc)))

                (else
                 (loop (cdr items) (cons item acc))))))))

;; cddddr helper
(define (cddddr x) (cdr (cdddr x)))

;; Extract strap-port bindings from actuals list.
;; Given a resolved process-type and a list of actual values,
;; match each strap-port in the type to the corresponding actual.
;; Returns alist of (("name" . value) ...) for strap ports.
;; Extract strap bindings from an instance.
;; Returns (strap-alist . remaining-bindings).
;; If actuals is non-empty, take straps from actuals.
;; Otherwise take the first N entries from bindings.
(define (extract-strap-from-instance proc-type actuals bindings env)
  (if (not (and (pair? proc-type) (eq? (car proc-type) 'process-type)))
      (cons '() bindings)
      (let* ((strap-ports
              (filter (lambda (p) (and (pair? p) (eq? (sexp-tag p) 'strap-port)))
                      (cdr proc-type)))
             (n-straps (length strap-ports)))
        (if (= n-straps 0)
            (cons '() bindings)
            (let* ((source (if (pair? actuals) actuals bindings))
                   (strap-vals (list-head-safe source n-straps))
                   (rest (if (pair? actuals) bindings
                             (list-tail-safe bindings n-straps))))
              (let loop ((straps strap-ports) (vals strap-vals) (acc '()))
                (if (or (null? straps) (null? vals))
                    (cons (reverse acc) rest)
                    (let* ((sp (car straps))
                           (strap-name (cadr sp))
                           (strap-type (cadddr sp))
                           (raw-val (car vals))
                           (val (if (number? raw-val) raw-val
                                    (eval-const raw-val env))))
                      (if (not (number? val))
                          (begin
                            (elab-error (string-append
                             "Semantic error: strap port '" strap-name
                             "' must be bound to a compile-time constant."))
                            (loop (cdr straps) (cdr vals) acc))
                          (begin
                            (check-strap-value! strap-name strap-type val)
                            (loop (cdr straps) (cdr vals)
                                  (cons (cons strap-name val) acc))))))))))))

;; list-head: take exactly n elements (standard Scheme, not in mscheme)
(define (list-head lst n)
  (if (<= n 0) '()
      (cons (car lst) (list-head (cdr lst) (- n 1)))))

;; Safe list-head: take at most n elements
(define (list-head-safe lst n)
  (if (or (<= n 0) (null? lst)) '()
      (cons (car lst) (list-head-safe (cdr lst) (- n 1)))))

;; Safe list-tail: skip at most n elements
(define (list-tail-safe lst n)
  (if (or (<= n 0) (null? lst)) lst
      (list-tail-safe (cdr lst) (- n 1))))

;; Check that a strap value falls within the declared type's range.
(define (check-strap-value! name ty val)
  (cond
   ;; nat[lo..hi] or int[lo..hi]: check lo <= val <= hi
   ((and (pair? ty) (integer-type? ty) (pair? (integer-ranges ty)))
    (let ((lo (car (integer-ranges ty))) (hi (cadr (integer-ranges ty))))
      (if (and (number? lo) (number? hi)
               (or (< val lo) (> val hi)))
          (elab-error (string-append
           "Range error: strap '" name "' value "
           (number->string val) " is outside the range ["
           (number->string lo) ".." (number->string hi) "].")))))
   ;; bits[W] or sbits[W]: check range based on width
   ((and (pair? ty) (bits-type? ty))
    (let ((w (integer-width ty)))
      (if (and (number? w) (or (< val 0) (>= val (expt 2 w))))
          (elab-error (string-append
           "Range error: strap '" name "' value "
           (number->string val) " is out of range for bits["
           (number->string w) "] (max " (number->string (- (expt 2 w) 1)) ").")))))
   ;; bool: check 0 or 1
   ((and (pair? ty) (bool-type? ty))
    (if (and (not (= val 0)) (not (= val 1)))
        (elab-error (string-append
         "Range error: strap '" name "' value "
         (number->string val) " is not a valid bool (must be 0 or 1)."))))
   ;; enum: check 0 <= val < count
   ((and (pair? ty) (enum-type? ty))
    (let ((count (length (enum-type-vals ty))))
      (if (or (< val 0) (>= val count))
          (elab-error (string-append
           "Range error: strap '" name "' value "
           (number->string val) " is out of range for enum with "
           (number->string count) " values.")))))
   ;; Other types: no check
   (else #f)))


;; ===================================================================
;; Task/proc body variable reference check
;; ===================================================================

;; Collect runtime variable names from chp-block items in a resolved
;; CHP block. These are the var-decl/var-decl-init nodes inside any
;; (chp-block (seq var-decl ... body ...)) siblings.
(define (collect-chp-var-names items)
  (let loop ((rest items) (acc '()))
    (if (null? rest) acc
        (let ((item (car rest)))
          (cond
            ;; Legacy chp-block wrapper: scan inside
            ((and (pair? item) (memq (car item) '(chp-block sequence)))
             (let scan ((body (cdr item)) (inner-acc acc))
               (cond
                 ((null? body) (loop (cdr rest) inner-acc))
                 ((not (pair? (car body))) (scan (cdr body) inner-acc))
                 ((and (pair? (car body)) (memq (car (car body)) '(seq sequence)))
                  ;; Recurse into seq/sequence children
                  (scan (append (cdr (car body)) (cdr body)) inner-acc))
                 ((memq (car (car body)) '(var-decl var-decl-init var-decl-infer))
                  (scan (cdr body) (cons (sexp-name (cadr (car body))) inner-acc)))
                 (else (scan (cdr body) inner-acc)))))
            ;; New format: var-decl directly in items list
            ((and (pair? item) (memq (car item) '(var-decl var-decl-init var-decl-infer)))
             (loop (cdr rest) (cons (sexp-name (cadr item)) acc)))
            ;; seq/sequence: recurse into children
            ((and (pair? item) (memq (car item) '(seq sequence)))
             (loop (cdr rest) (collect-chp-var-names (append (cdr item) acc))))
            (else (loop (cdr rest) acc)))))))

;; Check that an S-expression does not contain (id name) references
;; to any of the given variable names. Used to verify task/proc bodies
;; don't reference runtime variables.
(define (check-no-var-refs! decl-name body var-names)
  (if (and (pair? body) (not (null? var-names)))
      (cond
        ((and (eq? (sexp-tag body) 'id)
              (let ((rn (cadr body)))
                (memq (if (symbol? rn) rn (string->symbol rn)) var-names)))
         (let ((rn (cadr body)))
           (elab-error (string-append
            "Semantic error: task/procedure '" decl-name
            "' references runtime variable '"
            (symbol->string (if (symbol? rn) rn (string->symbol rn)))
            "'. Tasks and procedures declared at the top of a chp{} "
            "body cannot access variables declared below them."))))
        (else
         (for-each (lambda (child)
                     (if (pair? child)
                         (check-no-var-refs! decl-name child var-names)))
                   (cdr body))))))

;; ===================================================================
;; Process body resolver
;; ===================================================================

(define (resolve-process-body body env)
  ;; body is a list of blocks: (chp ...), (subcells ...), (prs ...), (env ...)
  (map (lambda (block)
         (if (not (pair? block)) block
             (case (sexp-tag block)
               ((chp)
                ;; A CHP block has top-level task/proc decls followed by
                ;; a chp-block with var declarations and executable code.
                ;; Resolve all items, then verify task/proc bodies don't
                ;; reference runtime variables from the chp-block.
                (let* ((resolved (map (lambda (s) (resolve-chp-item s env))
                                      (cdr block)))
                       ;; Collect runtime var names from chp-block siblings
                       (var-names (collect-chp-var-names resolved))
                       ;; Check task/proc bodies for var references
                       (dummy (for-each
                        (lambda (item)
                          (if (or (chp-proc-def? item) (chp-task-def? item))
                              (let ((name (if (chp-proc-def? item)
                                              (chp-proc-def-name item)
                                              (chp-task-def-name item)))
                                    (body (if (chp-proc-def? item)
                                              (chp-proc-def-body item)
                                              (chp-task-def-body item))))
                                (check-no-var-refs! name
                                                    body var-names))))
                        resolved)))
                  `(chp ,@resolved)))
               ((subcells)
                `(subcells ,@(expand-subcells (cdr block) env env)))
               ((prs) block)  ;; PRS is opaque
               ((env)
                `(env ,@(map (lambda (ne)
                               (if (and (pair? ne) (eq? (car ne) 'named-env))
                                   `(named-env ,(cadr ne)
                                               ,@(resolve-process-body (cddr ne) env))
                                   ne))
                             (cdr block))))
               (else block))))
       body))

;; Resolve an item inside a (chp ...) block. Items include:
;;   - regular CHP statements (seq, recv, send, loop, sel, ...)
;;   - (chp-proc-def name formals return-type body) — nested procedure decl
;;   - (chp-task-def  name formals return-type body) — nested task decl
;;   - (chp-block ...) — the begin...end statement block
;;   - (block (decls ...) (body ...)) — M3-style nested block
;;   - (var-decl ...) / (var-decl-init ...) — variable declarations
;;
;; Nested proc/task declarations are hoisted into the env for resolving
;; calls within the chp body. We keep the declaration in the output so
;; downstream tools (interpreter, synthesis) can see them.
(define (resolve-chp-item item env)
  (if (not (pair? item)) item
      (case (sexp-tag item)
        ((chp-proc-def)
         ;; (chp-proc-def name formals ret-type body-stmt)
         (let* ((name     (sexp-name (chp-proc-def-name item)))
                (name-key (sexp-name (chp-proc-def-name item)))
                (formals (chp-proc-def-formals item))
                (ret-type (chp-proc-def-ret-type item))
                (body (chp-proc-def-body item))
                ;; Bind the procedure in env for later calls
                (proc-decl `(proc-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name-key proc-decl)
           `(chp-proc-def ,name ,formals ,ret-type
                          ,(resolve-expr body env))))
        ((chp-task-def)
         (let* ((name     (sexp-name (chp-task-def-name item)))
                (name-key (sexp-name (chp-task-def-name item)))
                (formals (chp-task-def-formals item))
                (ret-type (chp-task-def-ret-type item))
                (body (chp-task-def-body item))
                (task-decl `(task-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name-key task-decl)
           `(chp-task-def ,name ,formals ,ret-type
                          ,(resolve-expr body env))))
        ((chp-block)
         ;; (chp-block stmts...) is the begin...end body
         `(chp-block ,@(map (lambda (s) (resolve-expr s env)) (cdr item))))

        ;; -------------------------------------------------------
        ;; M3-style nested block:
        ;;   (block (decls decl1 decl2 ...) (body stmt1 stmt2 ...))
        ;; Push a fresh scope, process declarations, resolve body,
        ;; scope pops automatically (child env is not shared back).
        ;; -------------------------------------------------------
        ((block)
         (let* ((decls-clause (block-decls item))
                (body-clause  (block-body item))
                (block-env (make-env env))
                ;; Process declarations in the new scope
                (resolved-decls
                 (map (lambda (d) (resolve-block-decl d block-env))
                      (cdr decls-clause)))
                ;; Resolve body statements in the block scope
                (resolved-body
                 (map (lambda (s) (resolve-expr s block-env))
                      (cdr body-clause))))
           `(block (decls ,@resolved-decls)
                   (body ,@resolved-body))))

        ;; const-def: bind value in scope for subsequent resolution
        ((const-def)
         (let* ((raw-name (const-def-name item))
                (name (sexp-name raw-name))
                (val (const-def-expr item)))
           (env-bind! env name val)
           item))

        ;; type-def: bind in scope for subsequent var-decl resolution
        ((type-def)
         (let* ((raw-name (type-def-name item))
                (name (sexp-name raw-name))
                (ty (type-def-type item)))
           (env-bind! env name ty)
           item))

        (else
         (resolve-expr item env)))))

;; Resolve a declaration inside a (block (decls ...) ...) form.
;; Adds bindings to the block's env and returns resolved decl.
(define (resolve-block-decl decl env)
  (if (not (pair? decl)) decl
      (case (sexp-tag decl)
        ((var-decl)
         (let* ((vn  (sexp-name (var-decl-name decl)))
                (vk  (sexp-name (var-decl-name decl)))
                (resolved `(var-decl ,vn ,(resolve-type (var-decl-type decl) env))))
           (env-bind! env vk (resolve-type (var-decl-type decl) env))
           resolved))
        ((var-decl-init)
         (let* ((vn  (sexp-name (var-decl-init-name decl)))
                (vk  (sexp-name (var-decl-init-name decl)))
                (ty  (resolve-type (var-decl-init-type decl) env))
                (init (resolve-expr (var-decl-init-expr decl) env)))
           (env-bind! env vk ty)
           `(var-decl-init ,vn ,ty ,init)))
        ((ghost-var-decl)
         (let* ((vn  (sexp-name (cadr decl)))
                (vk  (sexp-name (cadr decl)))
                (resolved `(ghost-var-decl ,vn
                                          ,(resolve-type (caddr decl) env))))
           (env-bind! env vk (resolve-type (caddr decl) env))
           resolved))
        ((ghost-var-decl-init)
         (let* ((vn  (sexp-name (cadr decl)))
                (vk  (sexp-name (cadr decl)))
                (ty  (resolve-type (caddr decl) env))
                (init (resolve-expr (cadddr decl) env)))
           (env-bind! env vk ty)
           `(ghost-var-decl-init ,vn ,ty ,init)))
        ((const-def const)
         ;; Constant declaration inside block scope — evaluate at elaboration time
         ;; New format: (const (id name) value) — extract name from (id ...)
         (let* ((raw-name (const-def-name decl))
                (name (if (and (pair? raw-name) (eq? (sexp-tag raw-name) 'id))
                          (cadr raw-name)
                          raw-name))
                (name-key (if (symbol? name) name (string->symbol name)))
                (val (eval-const (const-def-expr decl) env)))
           (env-bind! env name-key `(const-def ,name ,val))
           `(const-def ,name ,val)))
        ((chp-proc-def)
         ;; Procedure declaration inside block scope
         (let* ((name     (sexp-name (chp-proc-def-name decl)))
                (name-key (sexp-name (chp-proc-def-name decl)))
                (formals (chp-proc-def-formals decl))
                (ret-type (chp-proc-def-ret-type decl))
                (body (chp-proc-def-body decl))
                (proc-decl `(proc-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name-key proc-decl)
           `(chp-proc-def ,name ,formals ,ret-type
                          ,(resolve-expr body env))))
        ((chp-task-def)
         ;; Task declaration inside block scope
         (let* ((name     (sexp-name (chp-task-def-name decl)))
                (name-key (sexp-name (chp-task-def-name decl)))
                (formals (chp-task-def-formals decl))
                (ret-type (chp-task-def-ret-type decl))
                (body (chp-task-def-body decl))
                (task-decl `(task-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name-key task-decl)
           `(chp-task-def ,name ,formals ,ret-type
                          ,(resolve-expr body env))))
        (else decl))))


;; ===================================================================
;; Import resolution helper
;; ===================================================================

;; Try to resolve an import name: if not in env, try file resolution
(define (resolve-import-name! name global-env)
  (let* ((name-sym (if (symbol? name) name
                       (if (string? name) (string->symbol name)
                           (sexp-name name))))
         (name-str (symbol->string name-sym)))
    (if (not (env-lookup global-env name-sym))
        (if (member name-str *elab-loading-files*)
            (elab-error (string-append
             "Semantic error: circular import dependency involving '" name-str "'."))
            (resolve-file-import! name-str global-env)))))

;; ===================================================================
;; Multi-name from-import helper
;; ===================================================================
;;
;; The parser produces multi-name from-imports as:
;;   (from-import "Intf" "name1" "name2" (as "name3" "alias") ...)
;; Each element after position 1 (the interface name) is either:
;;   - a string: import that name unqualified
;;   - (as "orig" "local"): import orig as local

(define (process-from-import-names! env ir names)
  ;; ir: interface record; names: list of name-specs after intf name
  (for-each
   (lambda (name-spec)
     (cond
      ((string? name-spec)
       (env-from-import! env ir name-spec))
      ((symbol? name-spec)
       (env-from-import! env ir name-spec))
      ((and (pair? name-spec) (eq? (sexp-tag name-spec) 'as))
       (env-from-import! env ir (sexp-name (cadr name-spec)) (sexp-name (caddr name-spec))))
      (else
       (elab-error (string-append
        "Unrecognized from-import name spec")))))
   names))

;; ===================================================================
;; Dot disambiguation check
;; ===================================================================
;;
;; M3 rule: if a name refers to both an imported interface and a
;; variable/type in the same scope, it is an elaboration error.

(define (check-dot-ambiguity! env name context)
  (let ((binding (env-lookup-local env name))
        (import  (env-lookup-import env name)))
    (if (and binding import)
        (elab-error (string-append
         "Semantic error: '" name "' is ambiguous in " context
         " — it names both an imported interface and a local binding.")))))

