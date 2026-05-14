; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0
;
; elaborate.scm — Main elaboration pipeline
;
; Load order:
;   (load "types.scm")
;   (load "env.scm")
;   (load "generics.scm")
;   (load "elab-util.scm")
;   (load "elab-const.scm")
;   (load "elab-resolve.scm")
;   (load "elab-typecheck.scm")
;   (load "elaborate.scm")

;; Note: sexp-tag, node-arg1/arg2/arg3, node-children, get-def-body,
;; get-id-name, get-range-lo/hi are defined in elab-resolve.scm
;; (loaded before this file) and available here.

;; ===================================================================
;; Strip enum-val wrappers
;; ===================================================================

;; After type checking, (enum-val <enum-type> <integer>) nodes are no
;; longer needed.  Strip them back to bare integers so downstream
;; consumers (interpreter, code generator) see the same representation
;; as before.
(define (strip-enum-vals tree)
  (cond
   ((not (pair? tree)) tree)
   ((and (eq? (sexp-tag tree) 'enum-val) (= (length tree) 3))
    (caddr tree))
   (else (map strip-enum-vals tree))))

;; ===================================================================
;; Post-elaboration env — stored for symbol-table serialization.
;; Set by elaborate after all passes complete.  Read by serialize-env.
;; Reset to #f at the start of each elaboration.
;; ===================================================================
(define *elab-global-env* #f)

;; Per-module envs accumulated during Pass 3.  Alist: ((name . env) ...).
;; Used by serialize-env to produce module-scope frames.
(define *elab-module-envs* '())

;; ===================================================================
;; Main elaboration pipeline
;; ===================================================================

;; (elaborate file-sexp)
;;
;; Takes a (cast3-file decl ...) and returns a (flat-design process ...)
;; with all generics resolved, types concrete, subcells expanded.

(define (elaborate file-sexp)
  (if (not (and (pair? file-sexp) (eq? (sexp-tag file-sexp) 'cast3-file)))
      (error "elaborate: expected (cast3-file ...)"))

  (set! *elab-module-envs* '())

  (let ((global-env (make-env #f))
        (decls (cdr file-sexp))
        (processes '())
        (type-defs '())          ;; collected type-def declarations
        (const-defs '())         ;; collected const-def declarations (evaluated)
        (representations '())   ;; representation registry
        (externals '())         ;; external procedure declarations
        (topologies '()))        ;; subcells topology for compiler

    ;; === Pass 1: Register all top-level declarations ===
    (for-each
     (lambda (decl)
       (if (pair? decl)
           (case (sexp-tag decl)
             ((interface)
              ;; Check if it's a parameterized interface: (interface "Name" (params ...) body...)
              (if (and (pair? (cddr decl))
                       (pair? (caddr decl))
                       (eq? (sexp-tag (caddr decl)) 'params))
                  ;; Treat as generic-interface
                  (let ((gen-decl (cons 'generic-interface (cdr decl))))
                    ;; Check for duplicate parameter names
                    (let* ((params (cdr (caddr decl)))
                           (intf-params
                            (filter (lambda (p) (eq? (sexp-tag p) 'param-interface))
                                    params)))
                      (let dup-loop ((ps params) (seen '()))
                        (if (pair? ps)
                            (let ((pname (symbol->string (cadr (car ps)))))
                              (if (member pname seen)
                                  (elab-error (string-append
                                   "Semantic error: duplicate parameter name '"
                                   pname "' in generic '" (symbol->string (sexp-symbol (cadr decl))) "'.")))
                              (dup-loop (cdr ps) (cons pname seen)))))
                      ;; Check: const-def using interface param as value
                      (for-each
                       (lambda (item)
                         (if (and (pair? item) (eq? (sexp-tag item) 'const-def))
                             (let ((val-expr (caddr item)))
                               (if (and (pair? val-expr) (memq (sexp-tag val-expr) '(ident id)))
                                   (let ((ref-name (let ((n (cadr val-expr))) (symbol->string n))))
                                     (if (find (lambda (ip) (string=? (symbol->string (cadr ip)) ref-name))
                                               intf-params)
                                         (elab-error (string-append
                                          "Semantic error: '" ref-name
                                          "' is an interface parameter, not a value. "
                                          "Cannot use interface parameter as value in const '"
                                          (symbol->string (sexp-symbol (cadr item))) "'."))))))))
                       (cdddr decl)))
                    (env-bind! global-env
                               (string->symbol (string-append "generic-interface:" (symbol->string (sexp-symbol (cadr decl))))) gen-decl)
                    (env-bind! global-env (sexp-symbol (cadr decl)) gen-decl))
                  ;; Regular interface
                  (let ((ir (build-interface-record decl global-env)))
                    (env-bind! global-env (sexp-symbol (cadr decl)) ir)
                    (env-import! global-env ir))))

             ((generic-interface)
              ;; Register the generic interface template
              ;; Use a prefixed key so it doesn't collide with generic-module
              (env-bind! global-env (string->symbol (string-append "generic-interface:" (symbol->string (sexp-symbol (cadr decl))))) decl)
              ;; Also register under the bare name (may be overwritten by module)
              (env-bind! global-env (sexp-symbol (cadr decl)) decl))

             ((generic-module)
              ;; Register the generic module template under a prefixed key
              (env-bind! global-env (string->symbol (string-append "generic-module:" (symbol->string (sexp-symbol (cadr decl))))) decl)
              ;; Also register under bare name
              (env-bind! global-env (sexp-symbol (cadr decl)) decl))

             ((interface-inst)
              ;; Defer — handled in pass 2
              #f)

             ((module)
              ;; Defer — handled in pass 3
              #f)

             (else #f))))
     decls)

    ;; === Pass 2: Instantiate generics ===
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (sexp-tag decl) 'interface-inst))
           (let* ((inst-name (symbol->string (sexp-symbol (cadr decl))))
                  (inst-key  (sexp-symbol (cadr decl)))
                  ;; Parser may produce either:
                  ;;   (interface-inst "Name" "GenName" (actuals ...))    — old format
                  ;;   (interface-inst "Name" (instantiated-type (ident "GenName") (actuals ...)))
                  (raw-third (caddr decl))
                  (gen-name (if (and (pair? raw-third)
                                     (eq? (sexp-tag raw-third) 'instantiated-type))
                                ;; New format: extract from (instantiated-type (ident "X") (actuals ...))
                                ;; or (instantiated-type (id X) (actuals ...))
                                (let ((id-node (cadr raw-third)))
                                  (cond ((and (pair? id-node) (memq (sexp-tag id-node) '(ident id)))
                                         (let ((n (cadr id-node)))
                                           (symbol->string n)))
                                        (else id-node)))
                                ;; Old format: gen-name is a string
                                raw-third))
                  (actuals-clause (if (and (pair? raw-third)
                                           (eq? (sexp-tag raw-third) 'instantiated-type))
                                     ;; New format: actuals from instantiated-type
                                     (caddr raw-third)
                                     ;; Old format: fourth element of decl
                                     (cadddr decl)))
                  (raw-actuals (cdr actuals-clause))
                  ;; Try to resolve the generic name from another file
                  (dummy (resolve-import-name! gen-name global-env))
                  ;; Prefer generic-interface over generic-module for interface-inst
                  (gen-key (string->symbol gen-name))
                  (gen-intf-key (string->symbol (string-append "generic-interface:" gen-name)))
                  (generic (or (env-lookup global-env gen-intf-key)
                               (env-lookup global-env gen-key))))
             (if (not generic)
                 (error "elaborate: generic not found" gen-name))
             ;; Evaluate actual parameters
             (let* ((evaled-actuals (map (lambda (a) (eval-const a global-env))
                                        raw-actuals))
                    ;; Get formals from the generic
                    (params-clause (caddr generic))
                    (formals (cdr params-clause))
                    ;; Create substitution environment
                    (subst-env (make-env global-env)))

               ;; Check: wrong number of generic parameters
               (if (not (= (length formals) (length evaled-actuals)))
                   (elab-error (string-append
                    "Semantic error: generic '" gen-name "' expects "
                    (number->string (length formals))
                    " parameter(s) but got "
                    (number->string (length evaled-actuals)) ".")))

               ;; Check: duplicate parameter names in generic definition
               (let dup-loop ((fs formals) (seen '()))
                 (if (pair? fs)
                     (let ((pname (symbol->string (cadr (car fs)))))
                       (if (member pname seen)
                           (elab-error (string-append
                            "Semantic error: duplicate parameter name '"
                            pname "' in generic '" gen-name "'.")))
                       (dup-loop (cdr fs) (cons pname seen)))))

               ;; Bind each formal to its actual value
               (for-each
                (lambda (formal actual)
                  (let ((kind (car formal))
                        (name (symbol->string (cadr formal))))
                    (case kind
                      ((param-interface)
                       ;; Check: value where interface expected
                       (if (number? actual)
                           (elab-error (string-append
                            "Semantic error: generic parameter '" name
                            "' expects an interface but got value "
                            (number->string actual) ".")))
                       ;; Interface params: import so qualified access works
                       (if (interface-record? actual)
                           (env-import! subst-env actual name)
                           ;; If it's not yet an ir, try to look it up
                           (let ((ir (if (and (pair? actual)
                                              (eq? (sexp-tag actual) 'interface-record))
                                         actual
                                         (env-lookup global-env
                                                     (sexp-symbol actual)))))
                             (if (and ir (interface-record? ir))
                                 (env-import! subst-env ir name)
                                 (env-bind! subst-env name actual)))))
                      (else
                       ;; Check: interface where value expected
                       (if (interface-record? actual)
                           (elab-error (string-append
                            "Semantic error: generic parameter '" name
                            "' expects a value but got interface '"
                            (if (interface-record? actual)
                                (interface-record-name actual) "?")
                            "'.")))
                       (env-bind! subst-env name actual)))))
                formals (if (= (length formals) (length evaled-actuals))
                            evaled-actuals
                            ;; Pad/truncate to avoid zip crash
                            (let pad ((fa formals) (ea evaled-actuals) (acc '()))
                              (if (null? fa) (reverse acc)
                                  (pad (cdr fa) (if (null? ea) '() (cdr ea))
                                       (cons (if (null? ea) 0 (car ea)) acc))))))
               ;; Build the instantiated interface
               (let* ((body (cdddr generic))
                      (resolved-body (resolve-generic-body body subst-env))
                      (inst-sexp `(interface ,inst-name ,@resolved-body))
                      (ir (build-interface-record inst-sexp global-env)))
                 ;; Register in global env
                 (env-bind! global-env inst-key ir)
                 (env-import! global-env ir)
                 ;; Register for generic module instantiation (Pass 4.3)
                 ;; so the module body gets processed with E=8, M=23 etc.
                 (let ((param-alist
                        (map (lambda (f a) (cons (symbol->string (cadr f)) a))
                             formals evaled-actuals)))
                   (set! *elab-generic-instances*
                         (cons (list gen-name inst-name param-alist)
                               *elab-generic-instances*))))))))
     decls)

    ;; === Pass 2b: Handle derived-interface (parser's generic instantiation syntax) ===
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (sexp-tag decl) 'derived-interface))
           (let* ((inst-name (symbol->string (sexp-symbol (cadr decl))))
                  (parent (caddr decl)))
             (if (and (pair? parent)
                      (eq? (sexp-tag parent) 'instantiated-type))
                 ;; Has actuals: convert to interface-inst and process
                 (let* ((gen-name (symbol->string (sexp-symbol (cadr parent))))
                        (actuals-clause (caddr parent))
                        (inst-decl `(interface-inst ,inst-name ,gen-name
                                                    ,actuals-clause)))
                   ;; Demand-load the generic source if not yet available
                   (resolve-import-name! gen-name global-env)
                   (process-interface-inst! inst-decl global-env))
                 ;; No actuals: just an alias
                 (let* ((parent-name (symbol->string (sexp-symbol parent)))
                        (parent-key (sexp-symbol parent)))
                   (resolve-import-name! parent-name global-env)
                   (let ((ir (or (env-lookup global-env parent-key)
                                 (env-lookup-import global-env parent-name))))
                     (if ir
                         (begin
                           (env-bind! global-env (sexp-symbol inst-name) ir)
                           (env-import! global-env ir)))))))))
     decls)

    ;; === Pass 3: Process modules ===
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (sexp-tag decl) 'module))
           (let* ((mod-name (symbol->string (sexp-symbol (cadr decl))))
                  ;; Skip generic modules — Pass 4.3 handles them
                  ;; with proper parameter substitution
                  (is-generic (not (null? (filter
                    (lambda (gi) (string=? (car gi) mod-name))
                    *elab-generic-instances*)))))
             (if (not is-generic)
           (let* ((mod-env (make-env global-env)))
             ;; Process imports
             (for-each
              (lambda (item)
                (if (pair? item)
                    (case (car item)
                      ((import)
                       (let* ((raw-name (cadr item))
                              (name (symbol->string (sexp-symbol raw-name)))
                              (key (sexp-symbol raw-name)))
                         (resolve-import-name! name global-env)
                         ;; Look up the interface record: first try
                         ;; bindings, then imports.  register-file-decls!
                         ;; may have bound the name in global-env via
                         ;; env-bind! + env-import!.
                         (let ((ir (or (env-lookup global-env key)
                                       (env-lookup-import global-env name)
                                       ;; Fall back: re-run registration
                                       ;; if the file was cached but the
                                       ;; name isn't in THIS global-env.
                                       (let ((cached (*elab-parsed-files* 'retrieve name)))
                                         (if (not (eq? cached '*hash-table-search-failed*))
                                             (begin
                                               (register-file-decls! cached global-env)
                                               (or (env-lookup global-env key)
                                                   (env-lookup-import global-env name)))
                                             ;; Not a cached file — try re-registering
                                             ;; ALL cached files (the name might be an
                                             ;; interface-inst created by a different file)
                                             (begin
                                               (for-each
                                                (lambda (fkey)
                                                  (let ((fsexp (*elab-parsed-files* 'retrieve fkey)))
                                                    (if (not (eq? fsexp '*hash-table-search-failed*))
                                                        (register-file-decls! fsexp global-env))))
                                                (*elab-parsed-files* 'keys))
                                               (or (env-lookup global-env key)
                                                   (env-lookup-import global-env name))))))))
                           (if ir (env-import! mod-env ir)
                               (elab-error (string-append
                                "Import error: interface '" name
                                "' not found."))))))
                      ((import-as)
                       (let* ((raw-name (cadr item))
                              (name (symbol->string (sexp-symbol raw-name)))
                              (key (sexp-symbol raw-name)))
                         (resolve-import-name! name global-env)
                         (let ((ir (or (env-lookup global-env key)
                                       (env-lookup-import global-env name))))
                           (if ir (env-import! mod-env ir (caddr item))
                               (elab-error (string-append
                                "Import error: interface '" name
                                "' not found."))))))
                      ((from-import)
                       ;; Multi-name from-import:
                       ;;   (from-import "Intf" "x" "y" (as "z" "w") ...)
                       (let* ((raw-name (cadr item))
                              (name (qname-base-name raw-name))
                              (key (sexp-symbol raw-name))
                              (names (cddr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (or (env-lookup global-env key)
                                       (env-lookup-import global-env name))))
                           (if ir
                               (process-from-import-names! mod-env ir names)
                               (elab-error (string-append
                                "Import error: interface '" name
                                "' not found."))))))
                      ((from-import-as)
                       (let* ((raw-name (cadr item))
                              (name (qname-base-name raw-name))
                              (key (sexp-symbol raw-name)))
                         (resolve-import-name! name global-env)
                         (let ((ir (or (env-lookup global-env key)
                                       (env-lookup-import global-env name))))
                           (if ir (env-from-import! mod-env ir
                                                    (caddr item) (cadddr item))))))
                      (else #f))))
              (cddr decl))

             ;; Make exported interface names visible unqualified
             (let ((exports-clause (find-exports decl)))
               (if exports-clause
                   (for-each
                    (lambda (export-entry)
                      ;; export-entry may be:
                      ;;   "Name"                  — plain string
                      ;;   (qualified "I" "T")     — qualified name
                      ;;   (instantiated "I" (actuals ...))
                      ;;   (inst-qualified "I" (actuals ...) "T")
                      ;; Extract the base interface name for lookup.
                      (let ((intf-key (sexp-symbol export-entry)))
                        (let ((ir (env-lookup global-env intf-key)))
                          (if (and ir (interface-record? ir))
                              ;; Bind each name from the interface into mod-env
                              (for-each
                               (lambda (binding)
                                 (env-bind! mod-env (sexp-symbol (car binding)) (cdr binding)))
                               (interface-record-bindings ir))))))
                    (cdr exports-clause))))

             ;; Dot disambiguation: check that no imported interface
             ;; name collides with a local binding.
             (for-each
              (lambda (imp-pair)
                (check-dot-ambiguity! mod-env (car imp-pair)
                                      (string-append "module '" mod-name "'")))
              (env-imports mod-env))

             ;; Process reveals and other body items
             (for-each
              (lambda (item)
                (if (pair? item)
                    (case (car item)
                      ((reveal)
                       ;; (reveal "T" (process block ...))
                       ;; New parser may emit (reveal (ident "T") ...); use sexp-symbol.
                       (let* ((type-name (symbol->string (sexp-symbol (cadr item))))
                              (body (caddr item)))
                         ;; Check: type-name must be declared in an exported interface
                         (check-reveal-in-exports! type-name mod-name
                                                   decl global-env)
                         (if (and (pair? body) (eq? (sexp-tag body) 'process))
                             (let* ((blocks (cdr body))
                                    (resolved-blocks
                                     (resolve-process-body blocks mod-env))
                                    ;; Get the interface's type declaration
                                    ;; for port info
                                    (port-info (get-port-info mod-name type-name
                                                              global-env decl)))
                               ;; Check: revealed process has all interface ports
                               (check-reveal-ports! mod-name type-name
                                                    port-info blocks global-env)
                               (set! processes
                                     (cons `(process ,mod-name ,type-name
                                                     ,port-info
                                                     ,@resolved-blocks)
                                           processes))))))

                      ;; reveal-partial: (reveal-partial "T" qualified_name_type)
                      ;; qualified_name_type may be:
                      ;;   (qualified-type "I" "T")
                      ;;   (inst-type "I" (actuals ...) "T")
                      ;;   (named-type "T")
                      ;; Records subtype relationship for CDB-3 / proof chain.
                      ;; No code generation — it's a refinement claim.
                      ((reveal-partial)
                       (let* ((type-name (symbol->string (sexp-symbol (cadr item))))
                              (super-type-raw (caddr item))
                              ;; Resolve the super-type so inst-type gets
                              ;; expanded if the generic is available.
                              (super-type (resolve-type super-type-raw mod-env))
                              (port-map (if (> (length item) 3) (cadddr item) '())))
                         ;; Store the refinement claim in the module env
                         (env-bind! mod-env
                                    (string-append "__subtype__" type-name)
                                    `(subtype-claim ,type-name ,super-type
                                                    ,port-map))))

                      ((const-def)
                       (let* ((ckey (sexp-symbol (cadr item)))
                              (cname (symbol->string (sexp-symbol (cadr item))))
                              (val (eval-const (caddr item) mod-env)))
                         (env-bind! mod-env ckey
                                    `(const-def ,cname ,val))
                         (set! const-defs
                               (cons `(const-def ,cname ,val)
                                     const-defs))))

                      ((type-def)
                       (env-bind! mod-env (sexp-symbol (cadr item)) item)
                       (set! type-defs (cons item type-defs)))

                      ;; External procedure: preserve in flat-design for FFI
                      ((func-external)
                       (set! externals (cons item externals)))

                      ;; Function definition: resolve body and emit in flat-design.
                      ;; (func-def "name" (formals ...) return-type body)
                      ;; Resolve types in formals, return type, and body.
                      ((func-def)
                       (let* ((fkey (sexp-symbol (cadr item)))
                              (fname (symbol->string (sexp-symbol (cadr item))))
                              (formals (caddr item))
                              (ret-type (cadddr item))
                              (body (if (> (length item) 4) (car (cddddr item)) '()))
                              ;; Resolve types in formals
                              (resolved-formals
                               (if (and (pair? formals) (eq? (sexp-tag formals) 'formals))
                                   (cons 'formals
                                         (map (lambda (f)
                                                (if (and (pair? f) (eq? (sexp-tag f) 'formal)
                                                         (> (length f) 3))
                                                    (if (> (length f) 4)
                                                        `(formal ,(cadr f) ,(caddr f)
                                                                 ,(resolve-type (cadddr f) mod-env)
                                                                 ,(resolve-expr (car (cddddr f)) mod-env))
                                                        `(formal ,(cadr f) ,(caddr f)
                                                                 ,(resolve-type (cadddr f) mod-env)))
                                                    f))
                                              (cdr formals)))
                                   formals))
                              ;; Resolve return type
                              (resolved-ret (resolve-type ret-type mod-env))
                              ;; Resolve body expressions
                              (resolved-body (resolve-expr body mod-env)))
                         (let ((resolved-def `(func-def ,fname ,resolved-formals
                                                          ,resolved-ret ,resolved-body)))
                           ;; Bind in mod-env so call sites can find formals
                           ;; (needed for default parameter insertion)
                           (env-bind! mod-env fkey resolved-def)
                           (set! externals (cons resolved-def externals)))))

                      ;; Abstraction declaration (module level, with bodies)
                      ;; Names may be "string" or (qualified "I" "T")
                      ;; Optional (contracts ...) node after gamma
                      ((abstraction)
                       (let* ((concrete-name (cadr item))
                              (abstract-name (caddr item))
                              (rest (cdddr item))
                              (alpha-node (car rest))
                              (gamma-node (cadr rest))
                              (contracts-node
                                (let ((tail (cddr rest)))
                                  (if (and (pair? tail) (pair? (car tail))
                                           (eq? (caar tail) 'contracts))
                                      (car tail) #f)))
                              (concrete-str
                                (if (string? concrete-name) concrete-name
                                    (string-append (cadr concrete-name) "."
                                                   (caddr concrete-name))))
                              (abstract-str
                                (if (string? abstract-name) abstract-name
                                    (string-append (cadr abstract-name) "."
                                                   (caddr abstract-name))))
                              ;; Extract alpha info
                              (alpha-proc-name (cadr alpha-node))
                              (alpha-formals (caddr alpha-node))
                              (alpha-ret-type (cadddr alpha-node))
                              (alpha-body (car (cddddr alpha-node)))
                              ;; Extract gamma info
                              (gamma-proc-name (cadr gamma-node))
                              (gamma-formals (caddr gamma-node))
                              (gamma-ret-type (cadddr gamma-node))
                              (gamma-body (car (cddddr gamma-node))))
                         ;; Register alpha and gamma as procedures
                         (env-bind! mod-env alpha-proc-name
                           `(func-def ,alpha-proc-name ,alpha-formals
                                      ,alpha-ret-type ,alpha-body))
                         (env-bind! mod-env gamma-proc-name
                           `(func-def ,gamma-proc-name ,gamma-formals
                                      ,gamma-ret-type ,gamma-body))
                         ;; Record the representation mapping with qualified names
                         (set! representations
                           (cons (if contracts-node
                                     `(representation
                                        ,concrete-name ,abstract-name
                                        ,alpha-proc-name ,gamma-proc-name
                                        ,contracts-node)
                                     `(representation
                                        ,concrete-name ,abstract-name
                                        ,alpha-proc-name ,gamma-proc-name))
                                 representations))
                         ;; Store in mod-env for later reference
                         (env-bind! mod-env
                           (string-append "__abstraction__"
                                          concrete-str "->" abstract-str)
                           item)))

                      ;; Module body: executable code from begin..end.
                      ;; Resolve names, then execute via interp-stmt.
                      ;; Channel operations are fatal (no processes running).
                      ((module-body)
                       (let ((resolved (resolve-expr (cadr item) mod-env)))
                         ;; Execute the module body statements
                         (interp-stmt resolved mod-env '() '())
                         ;; Preserve in flat-design for the compiler
                         (set! externals
                               (cons `(module-body ,mod-name ,resolved)
                                     externals))))

                      ;; exports, import, from-import etc. are handled
                      ;; above or are structural nodes — pass through.
                      (else #f))))
              (cddr decl))
             ;; Store module env for symbol-table serialization
             (set! *elab-module-envs*
                   (cons (cons mod-name mod-env) *elab-module-envs*)))))))
     decls)

    ;; === Pass 3.5: Process imported module bodies ===
    ;; Modules from demand-loaded files were cached in
    ;; *elab-module-cache* but their reveal'd process bodies
    ;; were not processed.  Walk the cache and emit processes
    ;; for any module that has a reveal with a process body.
    ;; Skip modules already processed in Pass 3 (they appear
    ;; in the current file's decls).
    ;;
    ;; Generic modules: if a module's name appears in
    ;; *elab-generic-instances*, it is a generic module whose
    ;; interface was instantiated with concrete parameters.
    ;; Instead of emitting a process with unresolved generic params,
    ;; emit one process per instantiation with the actual parameter
    ;; values bound in the environment.
    (let ((local-mod-names
           (map (lambda (d) (symbol->string (sexp-symbol (cadr d))))
                (filter (lambda (d)
                          (and (pair? d) (eq? (sexp-tag d) 'module)))
                        decls))))
      (for-each
       (lambda (mod-name)
         (if (not (member mod-name local-mod-names))
             (let ((mod-decl (*elab-module-cache* 'retrieve mod-name)))
               (if (and (not (eq? mod-decl (quote *hash-table-search-failed*)))
                        (pair? mod-decl)
                        (eq? (sexp-tag mod-decl) 'module))
                   ;; Check if this module has generic instantiations
                   (let ((instances
                          (filter (lambda (gi) (string=? (car gi) mod-name))
                                  *elab-generic-instances*)))
                     (if (null? instances)
                         ;; Non-generic module: process as before
                         (process-imported-module-body!
                          mod-name mod-decl global-env
                          (lambda (proc) (set! processes (cons proc processes))))
                         ;; Generic module: instantiate for each instance
                         (for-each
                          (lambda (gi)
                            (let ((inst-name (cadr gi))
                                  (param-alist (caddr gi)))
                              (process-generic-module-instance!
                               mod-name inst-name param-alist
                               mod-decl global-env
                               (lambda (proc)
                                 (set! processes (cons proc processes))))))
                          instances)))))))
       (*elab-module-cache* 'keys)))

    ;; === Pass 4.5: Instantiate subcell processes ===
    ;; For each process with subcells, look up each subcell's
    ;; generic module, instantiate it with the actuals, and emit
    ;; a new process for each instance. This makes the flat-design
    ;; complete for the interpreter (which needs CHP bodies for
    ;; every process it runs).
    ;; Also preserve topology info for the compiler back-end.
    (let ((inst-procs '()))
      (for-each
       (lambda (proc)
         (if (and (pair? proc) (eq? (sexp-tag proc) 'process))
             (let ((proc-name (cadr proc))
                   (blocks (cddddr proc)))
               (for-each
                (lambda (block)
                  (if (and (pair? block) (eq? (sexp-tag block) 'subcells))
                      (begin
                        ;; Preserve the subcells block as a topology node
                        (set! topologies
                              (cons `(topology ,proc-name ,@(cdr block))
                                    topologies))
                        ;; Instantiate each subcell process
                        (for-each
                         (lambda (item)
                           (if (and (pair? item) (eq? (sexp-tag item) 'instance))
                               (let* ((inst-name (cadr item))
                                      (proc-type (caddr item))
                                      (actuals-clause (cadddr item))
                                      (actuals (if (and (pair? actuals-clause)
                                                        (eq? (sexp-tag actuals-clause) 'actuals))
                                                   (cdr actuals-clause) '()))
                                      (intf-name
                                       (let ((raw
                                              (or (if (and (pair? proc-type)
                                                          (eq? (sexp-tag proc-type) 'qualified-type))
                                                     (cadr proc-type) #f)
                                                  ;; inst-type: (inst-type name actuals ...)
                                                  (if (and (pair? proc-type)
                                                           (eq? (sexp-tag proc-type) 'inst-type))
                                                      (cadr proc-type) #f)
                                                  ;; named-type: (named-type name)
                                                  (if (and (pair? proc-type)
                                                           (eq? (sexp-tag proc-type) 'named-type))
                                                      (cadr proc-type) #f)
                                                  ;; (ident name) or (id name) — direct AST node
                                                  (if (and (pair? proc-type)
                                                           (memq (sexp-tag proc-type) '(ident id)))
                                                      (let ((n (cadr proc-type)))
                                                        (symbol->string n))
                                                      #f)
                                                  (let ((si (find-clause 'source-intf (cdddr item))))
                                                    (if si (cadr si) #f)))))
                                         ;; Ensure we have a string, not an AST node
                                         (if raw (symbol->string (sexp-symbol raw)) #f)))
                                      (inst-proc
                                       (if intf-name
                                           (instantiate-subcell-process
                                            inst-name intf-name actuals
                                            global-env decls) #f)))
                                 (if inst-proc
                                     (set! inst-procs (cons inst-proc inst-procs))))))
                         (cdr block)))))
                blocks))))
       processes)
      ;; Append instantiated processes to the main list
      (set! processes (append inst-procs processes)))

    ;; === Pass 4.8: Module self-export enforcement ===
    ;; Every module must export its like-named interface.
    ;; Export entries may be plain strings or qualified/instantiated
    ;; names; use qname-base-name to extract the base name.
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (sexp-tag decl) 'module))
           (let* ((mod-name (symbol->string (sexp-symbol (cadr decl))))
                  (exports-clause (find-exports decl)))
             (if exports-clause
                 (let ((exported-base-names
                        (map qname-base-name (cdr exports-clause))))
                   ;; Check that the module's own name is among its exports
                   (if (not (member mod-name exported-base-names))
                       (elab-warning (string-append
                        "Module '" mod-name
                        "' does not export its like-named interface."))))))))
     decls)

    ;; === Pass 4.9: Completeness check ===
    ;; Verify every reachable interface has a backing module.
    (let ((module-names
           (map (lambda (d) (symbol->string (sexp-symbol (cadr d))))
                (filter (lambda (d)
                          (and (pair? d) (eq? (sexp-tag d) 'module)))
                        decls)))
          (interface-names
           (map (lambda (d) (symbol->string (sexp-symbol (cadr d))))
                (filter (lambda (d)
                          (and (pair? d) (eq? (sexp-tag d) 'interface)))
                        decls))))
      (for-each
       (lambda (intf-name)
         (if (not (member intf-name module-names))
             (elab-warning (string-append
              "Completeness: interface '" intf-name
              "' has no backing module in this compilation unit."))))
       interface-names))

    ;; === Pass 4.95: Export completeness verification ===
    ;; Every exported opaque type must have a revelation in the
    ;; module body.  Every exported procedure must have a body.
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (sexp-tag decl) 'module))
           (let* ((mod-name (symbol->string (sexp-symbol (cadr decl))))
                  (exports-clause (find-exports decl))
                  (intf-names (if exports-clause
                                  (map qname-base-name (cdr exports-clause))
                                  (list mod-name)))
                  (body-items (cddr decl))
                  ;; Collect revealed names from module body
                  (revealed-names
                   (let loop ((items body-items) (acc '()))
                     (if (null? items) acc
                         (let ((item (car items)))
                           (if (and (pair? item) (eq? (sexp-tag item) 'reveal))
                               (loop (cdr items) (cons (symbol->string (sexp-symbol (cadr item))) acc))
                               (loop (cdr items) acc)))))))
             (for-each
              (lambda (intf-name)
                (let ((ir (env-lookup global-env (string->symbol intf-name))))
                  (if (and ir (interface-record? ir))
                      (for-each
                       (lambda (binding)
                         (let ((bname (car binding))
                               (bdecl (cdr binding)))
                           (if (pair? bdecl)
                               (case (car bdecl)
                                 ((type-opaque)
                                  (if (not (member bname revealed-names))
                                      (elab-error (string-append
                                       "Export completeness: opaque type '"
                                       bname "' in interface '" intf-name
                                       "' has no revelation in module '"
                                       mod-name "'."))))
                                 ((func-external)
                                  (if (not (member bname revealed-names))
                                      (elab-error (string-append
                                       "Export completeness: external procedure '"
                                       bname "' in interface '" intf-name
                                       "' has no body in module '"
                                       mod-name "'."))))
                                 (else #f)))))
                       (interface-record-bindings ir)))))
              intf-names))))
     decls)

    ;; === Pass 4.9: Collect func-defs from imported files ===
    ;; Pass 3 collects func-defs from the DIRECT input file's modules.
    ;; But imported modules (loaded via register-file-decls!) may also
    ;; have func-defs that the compiler needs for inlining. Scan the
    ;; parsed-file cache for func-defs from all imported files.
    (for-each
     (lambda (key)
       (let ((fsexp (*elab-parsed-files* 'retrieve key)))
         (if (and (pair? fsexp) (not (eq? fsexp '*hash-table-search-failed*)))
             (let collect ((items (cdr fsexp)))
               (if (pair? items)
                   (let ((item (car items)))
                     (if (and (pair? item) (eq? (sexp-tag item) 'module))
                         ;; Found a module — scan its body for func-defs
                         (let* ((mod-name (cadr item))
                                (mod-env (make-env global-env))
                                ;; Bind imported interfaces into mod-env
                                (dummy (for-each
                                        (lambda (mi)
                                          (if (and (pair? mi)
                                                   (eq? (sexp-tag mi) 'import))
                                              (let* ((ikey (sexp-symbol (cadr mi)))
                                                     (ir (env-lookup global-env ikey)))
                                                (if (and ir (interface-record? ir))
                                                    (for-each
                                                     (lambda (b)
                                                       (env-bind! mod-env (sexp-symbol (car b)) (cdr b)))
                                                     (interface-record-bindings ir))))))
                                        (cddr item)))
                                ;; Also bind module-level const-defs into mod-env
                                ;; so that func-def bodies can resolve constant
                                ;; references like MASK, SIGN_BIT from ArithOps.
                                ;; Collect them into const-defs for the flat-design.
                                (dummy2 (for-each
                                         (lambda (mi)
                                           (if (and (pair? mi)
                                                    (eq? (sexp-tag mi) 'const-def))
                                               (let* ((ckey (sexp-symbol (cadr mi)))
                                                      (cname (symbol->string (sexp-symbol (cadr mi))))
                                                      (cval (eval-const (caddr mi) mod-env)))
                                                 (env-bind! mod-env ckey
                                                            `(const-def ,cname ,cval))
                                                 (set! const-defs
                                                       (cons `(const-def ,cname ,cval)
                                                             const-defs)))))
                                         (cddr item))))
                           (for-each
                            (lambda (mi)
                              (if (and (pair? mi) (eq? (sexp-tag mi) 'func-def)
                                       ;; Don't re-add if already present in
                                       ;; externals OR processes (the latter
                                       ;; has resolved func-defs from generic
                                       ;; module instantiation).
                                       (let ((fname (cadr mi)))
                                         (not (or (member fname
                                                    (map (lambda (e)
                                                           (if (and (pair? e)
                                                                    (eq? (sexp-tag e) 'func-def))
                                                               (cadr e) ""))
                                                         externals))
                                                  (member fname
                                                    (map (lambda (e)
                                                           (if (and (pair? e)
                                                                    (eq? (sexp-tag e) 'func-def))
                                                               (cadr e) ""))
                                                         processes))))))
                                  (let* ((fname (cadr mi))
                                         (formals (caddr mi))
                                         (ret-type (cadddr mi))
                                         (body (if (> (length mi) 4)
                                                   (car (cddddr mi)) '()))
                                         (resolved-formals
                                          (if (and (pair? formals)
                                                   (eq? (sexp-tag formals) 'formals))
                                              (cons 'formals
                                                    (map (lambda (f)
                                                           (if (and (pair? f)
                                                                    (eq? (sexp-tag f) 'formal)
                                                                    (> (length f) 3))
                                                               (if (> (length f) 4)
                                                                   `(formal ,(cadr f) ,(caddr f)
                                                                            ,(resolve-type
                                                                              (cadddr f) mod-env)
                                                                            ,(resolve-expr
                                                                              (car (cddddr f)) mod-env))
                                                                   `(formal ,(cadr f) ,(caddr f)
                                                                            ,(resolve-type
                                                                              (cadddr f) mod-env)))
                                                               f))
                                                         (cdr formals)))
                                              formals))
                                         (resolved-ret (resolve-type ret-type mod-env))
                                         (resolved-body (resolve-expr body mod-env)))
                                    (set! externals
                                          (cons `(func-def ,fname ,resolved-formals
                                                           ,resolved-ret ,resolved-body)
                                                externals)))))
                            (cddr item))))
                     (collect (cdr items))))))))
     (*elab-parsed-files* 'keys))

    ;; === Pass 5: Type checking ===
    ;; Each process is checked with its module-env (which has exports
    ;; and imports visible).  We store the env alongside the process
    ;; during pass 3 and retrieve it here.  For simplicity, we use
    ;; global-env which has all interface records.
    (for-each
     (lambda (proc)
       (if (and (pair? proc) (eq? (sexp-tag proc) 'process))
           (type-check-process! proc global-env)))
     (reverse processes))

    ;; === Pass 6: Collect imported const-defs and type-defs ===
    ;; Scan all imported interface records for const-defs and type-defs
    ;; that the interpreter needs. This includes enum types (for ordinals),
    ;; record types (for pack/unpack and field layout), represents-type
    ;; (for encoding values), and type aliases.
    (let ((imported-const-names '())
          (imported-type-names '()))
      ;; Walk all interface records in global-env for const-defs and type-defs.
      ;; Interface records have already-evaluated constant values from Pass 1-2.
      (for-each
       (lambda (filename)
         (let ((ir (env-lookup global-env (string->symbol filename))))
           (if (and ir (interface-record? ir))
               (for-each
                (lambda (binding)
                  (let ((name (car binding))
                        (val  (cdr binding)))
                    ;; const-def: (const-def "name" value)
                    (if (and (pair? val) (eq? (sexp-tag val) 'const-def)
                             (> (length val) 2) (number? (caddr val)))
                        (if (not (member name imported-const-names))
                            (begin
                              (set! imported-const-names
                                    (cons name imported-const-names))
                              (set! const-defs
                                    (cons `(const-def ,name ,(caddr val))
                                          const-defs))
                              ;; Also add qualified: Intf.name
                              (let ((qname (string-append filename "." name)))
                                (if (not (member qname imported-const-names))
                                    (begin
                                      (set! imported-const-names
                                            (cons qname imported-const-names))
                                      (set! const-defs
                                            (cons `(const-def ,qname ,(caddr val))
                                                  const-defs))))))))
                    ;; type-def: record-type, enum-type, represents-type, etc.
                    (if (and (pair? val)
                             (memq (car val) '(type-def type-opaque)))
                        (let ((texpr (caddr val)))
                          (if (and texpr (pair? texpr)
                                   (not (member name imported-type-names)))
                              (begin
                                (set! imported-type-names
                                      (cons name imported-type-names))
                                (set! type-defs
                                      (cons `(type-def ,name ,texpr)
                                            type-defs))))))))
                (interface-record-bindings ir)))))
       (*elab-parsed-files* 'keys))

    ;; === Pass 4.99: Collect interface-level func-defs ===
    ;; Interface declarations may contain func-def nodes (procedures
    ;; with bodies).  These must appear in the flat-design so the
    ;; interpreter can register them in its proc-table.
    (for-each
     (lambda (decl)
       (if (and (pair? decl)
                (memq (car decl) '(interface generic-interface)))
           (for-each
            (lambda (item)
              (if (and (pair? item) (eq? (car item) 'func-def))
                  (let ((fname (cadr item)))
                    ;; Only add if not already present in externals
                    (if (not (member fname
                              (map (lambda (e)
                                     (if (and (pair? e)
                                              (eq? (sexp-tag e) 'func-def))
                                         (cadr e) ""))
                                   externals)))
                        (set! externals (cons item externals))))))
            (cddr decl))))
     decls)

    ;; === Pass 5.5: Strip enum-val wrappers ===
    ;; The resolver wraps enum member accesses as (enum-val <type> <int>)
    ;; so the type checker can verify enum assignments. Now strip them
    ;; back to bare integers for the code generator.
    (set! processes (strip-enum-vals processes))
    (set! const-defs (strip-enum-vals const-defs))
    (set! externals (strip-enum-vals externals))

    ;; Store the env for downstream symbol-table serialization
    (set! *elab-global-env* global-env)

    ;; Build output
    `(flat-design ,@(reverse const-defs)
                  ,@(reverse type-defs)
                  ,@(reverse processes)
                  ,@(reverse representations)
                  ,@(reverse externals)
                  ,@(reverse topologies)))))


;; ===================================================================
;; Pass 3.5 helpers: process imported module bodies
;; ===================================================================

;; Process a non-generic imported module body.
;; Extracts reveal'd process bodies and calls emit-proc on each.
(define (process-imported-module-body! mod-name mod-decl global-env emit-proc)
  (let* ((mod-body (cddr mod-decl))
         (mod-env (make-env global-env)))
    ;; Process imports within the module
    (for-each
     (lambda (item)
       (if (and (pair? item) (eq? (car item) 'import))
           (let* ((name (symbol->string (sexp-symbol (cadr item))))
                  (ikey (sexp-symbol (cadr item))))
             (resolve-import-name! name global-env)
             (let ((ir (or (env-lookup global-env ikey)
                           (env-lookup-import global-env name))))
               (if ir (env-import! mod-env ir))))))
     mod-body)
    ;; Make exported interface names visible
    (let ((exports-clause (find-exports mod-decl)))
      (if exports-clause
          (for-each
           (lambda (export-entry)
             (let ((intf-key (sexp-symbol export-entry)))
               (let ((ir (env-lookup global-env intf-key)))
                 (if (and ir (interface-record? ir))
                     (for-each
                      (lambda (binding)
                        (env-bind! mod-env (sexp-symbol (car binding)) (cdr binding)))
                      (interface-record-bindings ir))))))
           (cdr exports-clause))))
    ;; Process reveals
    (for-each
     (lambda (item)
       (if (and (pair? item) (eq? (sexp-tag item) 'reveal))
           (let* ((type-name (symbol->string (sexp-symbol (cadr item))))
                  (body (caddr item)))
             (if (and (pair? body) (eq? (sexp-tag body) 'process))
                 (let* ((blocks (cdr body))
                        (resolved-blocks
                         (resolve-process-body blocks mod-env))
                        (port-info
                         (get-port-info mod-name type-name
                                        global-env mod-decl)))
                   (emit-proc `(process ,mod-name ,type-name
                                        ,port-info
                                        ,@resolved-blocks)))))))
     mod-body)))

;; Process a generic module body for a specific instantiation.
;; Binds the generic parameter values in the environment before
;; resolving the module's reveal'd process bodies.
(define (process-generic-module-instance! gen-name inst-name param-alist
                                          mod-decl global-env emit-proc)
  (let* ((mod-body (cddr mod-decl))
         (mod-env (make-env global-env))
         ;; Bind generic parameter values: E=8, M=23, etc.
         (_bind (for-each
                 (lambda (pair) (env-bind! mod-env (car pair) (cdr pair)))
                 param-alist))
         ;; Process imports within the module
         (_imports (for-each
                    (lambda (item)
                      (if (and (pair? item) (eq? (car item) 'import))
                          (let* ((name (symbol->string (sexp-symbol (cadr item))))
                                 (ikey (sexp-symbol (cadr item))))
                            (resolve-import-name! name global-env)
                            (let ((ir (or (env-lookup global-env ikey)
                                          (env-lookup-import global-env name))))
                              (if ir (env-import! mod-env ir))))))
                    mod-body))
         ;; Make the INSTANTIATED interface's bindings visible
         (inst-key (sexp-symbol inst-name))
         (_inst-bind (let ((ir (env-lookup global-env inst-key)))
                       (if (and ir (interface-record? ir))
                           (for-each
                            (lambda (binding)
                              (env-bind! mod-env (sexp-symbol (car binding)) (cdr binding)))
                            (interface-record-bindings ir)))))
         ;; Also import from exports clause
         (_exports (let ((exports-clause (find-exports mod-decl)))
                     (if exports-clause
                         (for-each
                          (lambda (export-entry)
                            (let ((ir (env-lookup global-env inst-key)))
                              (if (and ir (interface-record? ir))
                                  (for-each
                                   (lambda (binding)
                                     (env-bind! mod-env (sexp-symbol (car binding)) (cdr binding)))
                                   (interface-record-bindings ir)))))
                          (cdr exports-clause)))))
         ;; Look up instantiated interface for port info
         (inst-ir (env-lookup global-env inst-key)))
    ;; Process func-defs — resolve bodies with mod-env (has generic
    ;; params and interface constants like MASK, SIGN_BIT).
    (for-each
     (lambda (item)
       (if (and (pair? item) (eq? (car item) 'func-def))
           (let* ((fname (cadr item))
                  (formals (caddr item))
                  (ret-type (cadddr item))
                  (body (if (> (length item) 4) (car (cddddr item)) '()))
                  (resolved-formals
                   (if (and (pair? formals) (eq? (sexp-tag formals) 'formals))
                       (cons 'formals
                             (map (lambda (f)
                                    (if (and (pair? f) (eq? (sexp-tag f) 'formal)
                                             (> (length f) 3))
                                        (if (> (length f) 4)
                                            `(formal ,(cadr f) ,(caddr f)
                                                     ,(resolve-type (cadddr f) mod-env)
                                                     ,(resolve-expr (car (cddddr f)) mod-env))
                                            `(formal ,(cadr f) ,(caddr f)
                                                     ,(resolve-type (cadddr f) mod-env)))
                                        f))
                                  (cdr formals)))
                       formals))
                  (resolved-ret (resolve-type ret-type mod-env))
                  (resolved-body (resolve-expr body mod-env)))
             (emit-proc `(func-def ,fname ,resolved-formals
                                   ,resolved-ret ,resolved-body)))))
     mod-body)

    ;; Process reveals — emit process under the INSTANCE name.
    (for-each
     (lambda (item)
       (if (and (pair? item) (eq? (sexp-tag item) 'reveal))
           (let* ((type-name (symbol->string (sexp-symbol (cadr item))))
                  (body (caddr item)))
             (if (and (pair? body) (eq? (sexp-tag body) 'process))
                 (let* ((blocks (cdr body))
                        (resolved-blocks (resolve-process-body blocks mod-env))
                        (port-info
                         (if (and inst-ir (interface-record? inst-ir))
                             (let ((td (interface-record-lookup inst-ir type-name)))
                               (if (and td (pair? td)
                                        (memq (car td) '(type-opaque type-def))
                                        (pair? (caddr td))
                                        (eq? (car (caddr td)) 'process-type))
                                   `(ports ,@(cdr (caddr td)))
                                   (get-port-info inst-name type-name
                                                  global-env mod-decl)))
                             (get-port-info inst-name type-name
                                            global-env mod-decl))))
                   (let ((proc `(process ,inst-name ,type-name
                                         ,port-info
                                         ,@resolved-blocks)))
                     (emit-proc (subst-generic-params proc mod-env))))))))
     mod-body)))


;; ===================================================================
;; Pretty-printer for flat-design output
;; ===================================================================

(define (pp-sexp sexp port indent)
  (cond
   ((not (pair? sexp))
    (display (stringify sexp) port))

   (else
    (display "(" port)
    (pp-sexp (car sexp) port indent)
    (let ((rest (cdr sexp))
          (new-indent (+ indent 2)))
      ;; Handle dotted pair: (a . b) where b is not a list
      (if (and (not (pair? rest)) (not (null? rest)))
          (begin
            (display " . " port)
            (pp-sexp rest port new-indent))
          ;; Normal list: recurse into children
          (for-each
           (lambda (child)
             (newline port)
             (display (make-indent new-indent) port)
             (pp-sexp child port new-indent))
           rest)))
    (display ")" port))))

(define (make-indent n)
  (let loop ((i 0) (acc '()))
    (if (>= i n) (list->string acc)
        (loop (+ i 1) (cons #\space acc)))))

(define (pp-flat-design design)
  (pp-sexp design (current-output-port) 0)
  (newline))


;; ===================================================================
;; Multi-file flat-design merge (Phase 3)
;; ===================================================================
;;
;; merge-flat-designs: combine multiple (flat-design ...) S-expressions
;; into a single unified flat-design. Handles:
;;   - Process deduplication (by module-name + type-name pair)
;;   - Representation entries from all files
;;   - Name collision detection

(define (merge-flat-designs designs)
  ;; Collect all process and representation entries from all designs
  (let ((all-processes '())
        (all-reps '())
        (seen-procs '()))   ;; list of "mod.type" strings for dedup
    (for-each
     (lambda (design)
       (if (and (pair? design) (eq? (car design) 'flat-design))
           (for-each
            (lambda (entry)
              (cond
                ((and (pair? entry) (eq? (car entry) 'process))
                 (let* ((mod-name (symbol->string (sexp-symbol (cadr entry))))
                        (type-name (symbol->string (sexp-symbol (caddr entry))))
                        (key (string-append mod-name "." type-name)))
                   (if (member key seen-procs)
                       #f  ;; skip duplicate
                       (begin
                         (set! seen-procs (cons key seen-procs))
                         (set! all-processes (cons entry all-processes))))))
                ((and (pair? entry) (eq? (car entry) 'representation))
                 (set! all-reps (cons entry all-reps)))
                (else #f)))  ;; skip unknown entries
            (cdr design))))
     designs)
    ;; Build merged output
    (cons 'flat-design
          (append (reverse all-processes) (reverse all-reps)))))

;; elaborate-design: top-level entry point for multi-file elaboration.
;; Parses the root file, triggers demand-loading of imports, then
;; collects processes from all loaded modules into one flat-design.
;;
;; Architecture choice: Option B from the plan.
;; The single elaborate call on the root file already demand-loads
;; all imports via resolve-import-name! -> resolve-file-import!.
;; After elaboration, *elab-module-cache* contains module bodies
;; from all imported files. We elaborate each cached module that
;; hasn't already been processed, and merge the results.
(define (elaborate-design root-sexp)
  ;; Step 1: elaborate the root file (triggers demand-loading)
  (let ((root-result (elaborate root-sexp)))
    ;; Step 2: collect any additional flat-designs from cached modules
    ;; that were imported but whose processes may not be in root-result
    (let ((extra-designs '()))
      (for-each
       (lambda (mod-name)
         (let ((mod-sexp (*elab-module-cache* 'retrieve mod-name)))
           (if (not (eq? mod-sexp '*hash-table-search-failed*))
               ;; Check if this module's processes are already in root-result
               (if (not (find-process-in-design root-result mod-name))
                   ;; This module was imported but not instantiated as a subcell.
                   ;; Elaborate it independently and collect its processes.
                   (let ((file-sexp (make-single-module-file mod-sexp)))
                     (let ((extra (elaborate file-sexp)))
                       (set! extra-designs (cons extra extra-designs))))))))
       (*elab-module-cache* 'keys))
      ;; Step 3: merge root + extras
      (if (null? extra-designs)
          root-result
          (merge-flat-designs (cons root-result extra-designs))))))

;; Check if a flat-design already contains a process from the given module
(define (find-process-in-design design mod-name)
  (let loop ((entries (cdr design)))
    (if (null? entries) #f
        (let ((e (car entries)))
          (if (and (pair? e) (eq? (car e) 'process)
                   (eq? (sexp-symbol (cadr e)) (sexp-symbol mod-name)))
              #t
              (loop (cdr entries)))))))

;; Wrap a module S-expression in a minimal cast3-file for re-elaboration
(define (make-single-module-file mod-sexp)
  (list 'cast3-file mod-sexp))

;; ===================================================================
;; Command-line driver
;; ===================================================================
;;
;; Usage: mscheme -e '(load "elaborate.scm") (elaborate-file "input.sexp")'
;; Or pipe parser output:
;;   cast3fe foo.cast3 | mscheme -e '(load "elaborate.scm") (elaborate-stdin)'

(define (elaborate-file filename)
  ;; Set search path: root file's directory + existing search path + "."
  (let* ((dir (file-directory filename))
         (sexp (call-with-input-file filename
                 (lambda (p) (read p)))))
    ;; Reset import state
    (elab-reset-caches!)
    ;; Merge: root-dir first, then existing user-set paths, then "."
    (let ((existing *elab-search-path*))
      (elab-set-search-path!
        (dedupe-strings
          (append (if dir (list dir) '())
                  existing
                  (list ".")))))
    (let ((result (elaborate-design sexp)))
      (pp-flat-design result))))

;; Remove duplicate strings from a list (preserves first occurrence)
(define (dedupe-strings lst)
  (let loop ((rest lst) (seen '()) (acc '()))
    (if (null? rest) (reverse acc)
        (let ((s (car rest)))
          (if (member s seen)
              (loop (cdr rest) seen acc)
              (loop (cdr rest) (cons s seen) (cons s acc)))))))

;; Extract directory from a file path
(define (file-directory path)
  (let ((chars (string->list path)))
    (let loop ((i (- (length chars) 1)))
      (cond
       ((< i 0) ".")
       ((char=? (list-ref chars i) #\/)
        (list->string (take chars i)))
       (else (loop (- i 1))))))  )

;; take first n elements of a list
(define (take lst n)
  (if (or (<= n 0) (null? lst)) '()
      (cons (car lst) (take (cdr lst) (- n 1)))))

(define (elaborate-sexp-string str)
  ;; For testing: parse a string as sexp and elaborate
  (let* ((p (open-input-string str))
         (sexp (read p)))
    (elaborate sexp)))

;; open-input-string may not exist in mscheme; provide fallback via file
(define (elaborate-from-file input-file output-file)
  (let* ((sexp (call-with-input-file input-file (lambda (p) (read p))))
         (result (elaborate sexp)))
    (if output-file
        (call-with-output-file output-file
          (lambda (p) (pp-sexp result p 0) (newline p)))
        (pp-flat-design result))))

;; ===================================================================
;; Additional type checking helpers (Agent A additions)
