; elab-typecheck.scm — Type checking, semantic error detection
; Depends on: elab-util.scm, elab-const.scm, elab-resolve.scm
;
; Owns: type-check-process!, tc-find-port-list, tc-send!, tc-recv!,
; static-type-of, check-expr-names!, build-interface-record,
; get-port-info, all semantic checks.
;; ===================================================================
;; Error reporting
;; ===================================================================

(define *elab-errors* '())

(define (elab-error msg)
  (set! *elab-errors* (cons msg *elab-errors*))
  (display (string-append "ERROR: " msg NL-elab))
  (error (string-append "Elaboration error: " msg)))

(define (elab-warning msg)
  (display (string-append "WARNING: " msg NL-elab)))


;; Instantiate a subcell process: look up the module by interface name,
;; bind its generic params to actuals, and produce a (process ...) record
;; named after the instance.
;; Used by Pass 4.5 to expand subcells into full processes for the
;; interpreter and downstream tools.
(define (instantiate-subcell-process inst-name intf-name actuals
                                     global-env decls)
  ;; Find the module declaration in decls or the cross-file module cache
  (let ((mod-decl (or (find-module-decl-in intf-name decls)
                      (let ((cached-mod (*elab-module-cache* 'retrieve intf-name)))
                        (if (not (eq? cached-mod (quote *hash-table-search-failed*))) cached-mod #f)))))
    (if (not mod-decl) #f
        (let* ((is-generic (eq? (car mod-decl) 'generic-module))
               ;; For generic modules, get the formal params
               (params-clause (if is-generic (caddr mod-decl) #f))
               (formals (if (and params-clause
                                 (pair? params-clause)
                                 (eq? (car params-clause) 'params))
                            (cdr params-clause) '()))
               ;; Build a sub-environment with formals bound to actuals
               (sub-env (make-env global-env)))
          (if is-generic
              (let bind-loop ((fs formals) (as actuals))
                (if (and (pair? fs) (pair? as))
                    (let* ((formal (car fs))
                           (formal-name (cadr formal))
                           (actual (eval-const (car as) global-env)))
                      (env-bind! sub-env formal-name actual)
                      (bind-loop (cdr fs) (cdr as))))))
          ;; Find the reveal in the module body
          (let* ((mod-body (cdddr mod-decl))   ;; (skip name, params, exports)
                 (reveal (find-reveal-in-body mod-body)))
            (if (not reveal) #f
                (let* ((type-name (sexp-name (cadr reveal)))
                       (proc-body (caddr reveal))   ;; (process ...)
                       (blocks (if (and (pair? proc-body)
                                        (eq? (car proc-body) 'process))
                                   (cdr proc-body) '()))
                       ;; Resolve the body in the sub-environment
                       (resolved-blocks (resolve-process-body blocks sub-env))
                       ;; Find the interface declaration to get port types
                       (intf-decl (find-intf-decl-in intf-name decls))
                       ;; Resolve the port types using sub-env (for generics)
                       (port-info (resolve-intf-ports intf-decl type-name
                                                      sub-env)))
                  ;; Name the process after the instance, not the module
                  `(process ,inst-name ,type-name
                            ,port-info
                            ,@resolved-blocks))))))))

;; Find a tagged clause in a list: (find-clause 'source-intf items) → (source-intf "Name") or #f
(define (find-clause tag items)
  (cond ((null? items) #f)
        ((and (pair? (car items)) (eq? (car (car items)) tag)) (car items))
        (else (find-clause tag (cdr items)))))

;; Find a module declaration by name in the file decls
(define (find-module-decl-in name decls)
  (cond
   ((null? decls) #f)
   ((and (pair? (car decls))
         (memq (car (car decls)) '(module generic-module))
         (eq? (sexp-name (cadr (car decls))) (sexp-name name)))
    (car decls))
   (else (find-module-decl-in name (cdr decls)))))

;; Find an interface declaration by name in decls (interface or generic-interface)
(define (find-intf-decl-in name decls)
  (cond
   ((null? decls) #f)
   ((and (pair? (car decls))
         (memq (car (car decls)) '(interface generic-interface))
         (eq? (sexp-name (cadr (car decls))) (sexp-name name)))
    (car decls))
   (else (find-intf-decl-in name (cdr decls)))))

;; Resolve interface ports for a given type name, using env for generic params
;; Returns (ports (port name dir resolved-type) ...) or (ports) if not found
(define (resolve-intf-ports intf-decl type-name env)
  (if (not intf-decl) '(ports)
      (let* ((is-generic (eq? (car intf-decl) 'generic-interface))
             ;; For generic-interface, body starts at index 3 (skip params)
             ;; For interface, body starts at index 2
             (body (if is-generic (cdddr intf-decl) (cddr intf-decl)))
             (type-decl (find-type-opaque-by-name type-name body)))
        (if (not type-decl) '(ports)
            (let ((type-expr (caddr type-decl)))
              (if (and (pair? type-expr) (eq? (car type-expr) 'process-type))
                  ;; Resolve each port type using env
                  (cons 'ports
                        (map (lambda (p)
                               (if (and (pair? p) (eq? (car p) 'port))
                                   `(port ,(cadr p) ,(caddr p)
                                          ,(resolve-type (cadddr p) env))
                                   p))
                             (cdr type-expr)))
                  '(ports)))))))

;; Find type-opaque or type-def for a given type name
(define (find-type-opaque-by-name name items)
  (cond
   ((null? items) #f)
   ((and (pair? (car items))
         (memq (car (car items)) '(type-opaque type-def))
         (eq? (sexp-name (cadr (car items))) (sexp-name name)))
    (car items))
   (else (find-type-opaque-by-name name (cdr items)))))

;; Find the (reveal ...) in a module body
(define (find-reveal-in-body items)
  (cond
   ((null? items) #f)
   ((and (pair? (car items)) (eq? (car (car items)) 'reveal))
    (car items))
   (else (find-reveal-in-body (cdr items)))))

;; ===================================================================
;; Type checking (Pass 5)
;; ===================================================================

;; Check a single process for type errors
;; Find port entries for type-checking. Returns a list of (port ...) items,
;; or '() if ports cannot be determined (skip type-checking).
(define (tc-find-port-list ports-clause blocks mod-name global-env)
  (cond
   ;; Case 1: (ports (port ...) ...) — direct port entries
   ((and (pair? ports-clause) (eq? (car ports-clause) 'ports)
         (pair? (cdr ports-clause)))
    (cdr ports-clause))
   ;; Case 2: (process-type (port ...) ...) in blocks
   (else
    (let ((from-ptype (let loop ((items blocks))
                        (cond
                         ((null? items) #f)
                         ((and (pair? (car items))
                               (eq? (car (car items)) 'process-type))
                          (cdr (car items)))
                         (else (loop (cdr items)))))))
      (if from-ptype from-ptype
          ;; Case 3: interface record or raw interface sexp from global-env
          (let ((ir (env-lookup global-env (sexp-name mod-name))))
            (cond
             ;; Standard interface-record
             ((and ir (interface-record? ir))
              (let loop ((bindings (interface-record-bindings ir)))
                (cond
                 ((null? bindings) '())
                 (else
                  (let ((decl (cdr (car bindings))))
                    (if (and (pair? decl)
                             (memq (car decl) '(type-opaque type-def))
                             (> (length decl) 2)
                             (pair? (caddr decl))
                             (eq? (car (caddr decl)) 'process-type))
                        (cdr (caddr decl))
                        (loop (cdr bindings))))))))
             ;; Raw generic-interface or interface sexp
             ((and ir (pair? ir)
                   (memq (car ir) '(generic-interface interface)))
              (let* ((body (if (eq? (car ir) 'generic-interface)
                               (cdddr ir) (cddr ir)))
                     (td (find-type-opaque-by-name "T" body)))
                (if (and td (> (length td) 2)
                         (pair? (caddr td))
                         (eq? (car (caddr td)) 'process-type))
                    (cdr (caddr td))
                    '())))
             ;; Not found
             (else '()))))))))

(define (type-check-process! proc global-env)
  (let* ((mod-name (sexp-name (cadr proc)))
         (mod-key (sexp-name (cadr proc)))
         (ports-clause (cadddr proc))
         (blocks (cddddr proc)))
    ;; Build a type environment from port declarations
    (let ((type-env (make-env global-env)))
      ;; Make exported interface names visible (for type resolution)
      ;; Look up the interface with the same name as the module
      (let ((ir (env-lookup global-env mod-key)))
        (if (and ir (interface-record? ir))
            (for-each
             (lambda (binding)
               (env-bind! type-env (sexp-name (car binding)) (cdr binding)))
             (interface-record-bindings ir))))
      ;; Register port types — resolve through type-env.
      ;; Also enforce D8: port directions must be - or +, NOT +- (VAR).
      ;; +- is only legal in procedure parameters.
      ;;
      ;; Port sources (in priority order):
      ;;   1. (ports (port "name" dir type) ...) — the ports clause
      ;;   2. (process-type (port "name" dir type) ...) — for instantiated
      ;;      processes whose ports clause is empty (ports are wired to channels)
      ;;   3. Interface record from global-env: find type-opaque with
      ;;      process-type and extract ports (for same-file revealed processes)
      ;;   4. Skip type-checking if no ports recoverable (instantiated copy
      ;;      from cross-file import — the original module is checked separately)
      (let ((port-list (tc-find-port-list ports-clause blocks mod-name
                                           global-env)))
        ;; Register ports (may be empty for simple modules without interfaces)
        (begin
        (for-each
         (lambda (p)
           (cond
            ((and (pair? p) (eq? (car p) 'port))
             (let ((port-key (sexp-name (cadr p)))
                   (port-name (sexp-name (cadr p)))
                   (port-dir (caddr p))
                   (resolved (resolve-type-fully (cadddr p) type-env)))
               (if (or (eq? port-dir '+-) (equal? port-dir "+-"))
                   (elab-error (string-append
                    "Semantic error: port '" port-name
                    "' has direction '+-' (VAR) which is only legal for"
                    " procedure parameters, not process ports.")))
               ;; Warn if port type is string (not synthesizable)
               (if (string-type? resolved)
                   (elab-warning (string-append
                    "Warning: port '" port-name
                    "' has type 'string' which is not synthesizable.")))
               ;; Store port with direction tag for send/recv checks
               (env-bind! type-env port-key
                          (list (quote port-info) port-dir resolved))))
            ;; Strap ports: bind as constant in the type environment
            ((and (pair? p) (eq? (car p) 'strap-port))
             (let ((strap-key (sexp-name (cadr p)))
                   (resolved (resolve-type-fully (cadddr p) type-env)))
               (env-bind! type-env strap-key resolved)))))
         port-list)
      ;; Check each block
      (for-each
       (lambda (block)
         (if (pair? block)
             (case (car block)
               ((chp) (type-check-chp! (cdr block) type-env mod-name))
               ((subcells) (type-check-subcells! (cdr block) type-env
                                                  mod-name global-env))
               ;; M3-style: method reveals are type-checked like procedure
               ;; bodies in a fresh scope. They cannot send/recv/probe
               ;; (enforced by check-proc-body-blocking!).
               ((reveal-proc-method)
                (let ((method-env (make-env type-env)))
                  (check-proc-body-blocking! (caddr block) (cadr block)
                                             mod-name type-env)
                  (type-check-chp! (list (caddr block)) method-env mod-name)))
               ((reveal-task-method)
                ;; Tasks can block — no restriction
                (let ((task-env (make-env type-env)))
                  (type-check-chp! (list (caddr block)) task-env mod-name)))
               (else #f))))
       blocks))))))

;; Type-check CHP statements
;;; ================================================================
;;; Helper: unwrap port-info / ghost-info tags from env entries
;;; ================================================================

(define (unwrap-type info)
  (cond
   ((not info) #f)
   ((and (pair? info) (eq? (car info) 'port-info))  (caddr info))
   ((and (pair? info) (eq? (car info) 'ghost-info))  (cadr info))
   (else info)))

(define (is-ghost? info)
  (and info (pair? info) (eq? (car info) 'ghost-info)))

(define (port-dir info)
  (if (and info (pair? info) (eq? (car info) 'port-info))
      (cadr info)
      #f))

;;; ================================================================
;;; Designator checking — +/+- actuals must be writable designators
;;; ================================================================

;; A writable designator is: (id ...), (array-access ...), (member-access ...),
;; or (array-slice ...).  Literals, function calls, arithmetic, etc. are NOT.
;; Bit extraction (bits) is not writable (not an lvalue for CBR).
;; Also accept legacy (ident ...) / (field-access ...) for transition.
(define (is-designator? expr)
  (cond
   ((not (pair? expr)) #f)
   ;; New AST: bare values are not designators
   ((number? expr) #f)
   ((boolean? expr) #f)
   ((string? expr) #f)
   (else (memq (car expr) '(id ident array-access member-access field-access array-slice)))))

;;; ================================================================
;;; Normalize sugar types for comparison
;;; ================================================================
;;; nat-sugar-type W → nat-type 0 (2^W - 1)
;;; int-sugar-type W → int-type -(2^(W-1)) (2^(W-1) - 1)
;;; subrange-type lo hi → nat-type lo hi (if both non-negative)

(define (normalize-type t)
  (cond
   ((not (pair? t)) t)
   ;; New unified integer type: (integer branded? signed? width ranges)
   ((eq? (car t) 'integer)
    (let* ((branded (cadr t))
           (signed  (caddr t))
           (width   (cadddr t))
           (ranges  (car (cddddr t)))
           (w (if (pair? width) (unwrap-lit width) width)))
      ;; Unwrap any int-lit wrappers in width and ranges
      `(integer ,branded ,signed
                ,(if (number? w) w w)
                ,(if (pair? ranges)
                     (map unwrap-lit ranges)
                     ranges))))
   ;; Legacy type tags — keep for transition
   ((eq? (car t) 'nat-sugar-type)
    (let ((w (unwrap-lit (cadr t))))
      (if (number? w)
          `(integer #f #f ,w (0 ,(- (expt 2 w) 1)))
          t)))
   ((eq? (car t) 'int-sugar-type)
    (let ((w (unwrap-lit (cadr t))))
      (if (number? w)
          `(integer #f #t ,w (,(- (expt 2 (- w 1))) ,(- (expt 2 (- w 1)) 1)))
          t)))
   ((eq? (car t) 'bits-type)
    `(integer #f #f ,(unwrap-lit (cadr t)) ()))
   ((eq? (car t) 'sbits-type)
    `(integer #f #t ,(unwrap-lit (cadr t)) ()))
   ((eq? (car t) 'nat-type)
    `(integer #f #f () (,(unwrap-lit (cadr t)) ,(unwrap-lit (caddr t)))))
   ((eq? (car t) 'int-type)
    `(integer #f #t () (,(unwrap-lit (cadr t)) ,(unwrap-lit (caddr t)))))
   ((eq? (car t) 'nat-unbounded)
    `(integer #f #f () ()))
   ((eq? (car t) 'int-unbounded)
    `(integer #f #t () ()))
   ((eq? (car t) 'subrange-type)
    (let ((lo (unwrap-lit (cadr t))) (hi (unwrap-lit (caddr t))))
      (if (and (number? lo) (number? hi))
          `(integer #f #f () (,lo ,hi))
          t)))
   ;; Recursively normalize compound types
   ;; For array-type, normalize element type and unwrap index bounds
   ;; (array-elem-type relies on subrange-type tag to detect format)
   ((eq? (car t) 'array-type)
    (let ((idx (cadr t))
          (rest (cddr t)))
      (if (and (pair? idx) (memq (car idx) '(subrange-type)))
          ;; New format: (array-type (subrange-type lo hi) elem-type)
          ;; Unwrap int-lit in subrange bounds for consistent comparison
          (let ((sub-lo (unwrap-lit (cadr idx)))
                (sub-hi (unwrap-lit (caddr idx))))
            `(array-type (subrange-type ,sub-lo ,sub-hi)
                         ,(normalize-type (car rest))))
          ;; Old format: (array-type lo hi elem-type) — normalize lo, hi, elem
          (let ((lo (unwrap-lit idx))
                (hi (unwrap-lit (car rest)))
                (elem (normalize-type (cadr rest))))
            `(array-type ,lo ,hi ,elem)))))
   ((eq? (car t) 'open-array-type)
    `(open-array-type ,(normalize-type (cadr t))))
   ;; Record-type: normalize field types recursively
   ((eq? (car t) 'record-type)
    `(record-type ,@(map (lambda (f)
                           (if (and (pair? f) (eq? (car f) 'field))
                               `(field ,(cadr f) ,(normalize-type (caddr f)))
                               f))
                         (cdr t))))
   ;; Legacy bool-type / string-type → new boolean / string
   ((eq? (car t) 'bool-type) '(boolean #f))
   ((eq? (car t) 'string-type) '(string #f))
   (else t)))

;;; ================================================================
;;; Call-site type checking — parameter mode enforcement
;;; ================================================================
;;;
;;; For each actual/formal pair at a call site:
;;;   - (input):  assignability check (value is copied into formal)
;;;   + (output): exact type match, actual must be a designator
;;;   +- (VAR):   exact type match, actual must be a designator
;;;
;;; Open array formals: (open-array-type T) accepts any array whose
;;; element type matches T (exactly for +/+-, assignably for -).
;;;
;;; array-slice actuals have type (open-array-type ElemType(base)).

;; Check intrinsic argument types for b2i and i2b.
;; b2i(x): x must be boolean.  i2b(x): x must be integer.
(define (tc-intrinsic-args! proc-name raw-args type-env mod-name)
  (let ((pn (if (string? proc-name) (string->symbol proc-name) proc-name)))
  (cond
   ((eq? pn 'b2i)
    (if (not (null? raw-args))
        (let ((atype (static-type-of (car raw-args) type-env)))
          (if (and atype (not (bool-type? atype)))
              (elab-error (string-append
               "Type error: b2i() requires a bool argument, got "
               (type-description atype)
               " in module " mod-name "."))))))
   ((eq? pn 'i2b)
    (if (not (null? raw-args))
        (let ((atype (static-type-of (car raw-args) type-env)))
          (if (and atype (not (integer-type? atype)))
              (elab-error (string-append
               "Type error: i2b() requires an integer argument, got "
               (type-description atype)
               " in module " mod-name "."))))))
   (else #f))))

;; Short description of a type for error messages.
(define (type-description ty)
  (cond ((not (pair? ty)) (if ty (stringify ty) "unknown"))
        ((bool-type? ty) "bool")
        ((integer-type? ty)
         (let ((w (cadddr ty)))
           (if (number? w)
               (string-append "integer[" (number->string w) "]")
               "integer")))
        ((eq? (car ty) 'enum-type) "enum")
        ((eq? (car ty) 'record-type) "record")
        ((eq? (car ty) 'process-type) "process")
        (else (stringify ty))))

(define (tc-call-site! call-stmt type-env mod-name)
  (let* ((raw-name (cadr call-stmt))
         (proc-key (cond
                    ((symbol? raw-name) raw-name)
                    ((string? raw-name) (string->symbol raw-name))
                    ((and (pair? raw-name) (memq (car raw-name) '(ident id)))
                     (cadr raw-name))
                    (else #f)))
         (proc-name proc-key)
         (raw-args  (cddr call-stmt))
         (info      (if proc-key (env-lookup type-env proc-key) #f)))
    ;; Check intrinsic argument types: b2i requires bool, i2b requires integer.
    (if proc-name
        (tc-intrinsic-args! proc-name raw-args type-env mod-name))
    (if (not info) #f   ;; can't check — undefined (warning elsewhere)
        (let ((unwrapped (unwrap-type info)))
          (if (not (and (pair? unwrapped)
                        (memq (car unwrapped)
                              '(proc-def task-def func-def func-external))))
              #f   ;; not a callable — skip
              (let* ((formals-clause (caddr unwrapped))
                     (formals (if (and (pair? formals-clause)
                                      (eq? (car formals-clause) 'formals))
                                  (cdr formals-clause)
                                  '())))
                ;; Walk formals and actuals together
                (let loop ((fs formals) (as raw-args))
                  (if (or (null? fs) (null? as))
                      #f   ;; done (arity mismatch handled elsewhere if needed)
                      (let* ((formal (car fs))
                             ;; (formal "name" mode type)
                             (fname (if (and (pair? formal)
                                            (eq? (car formal) 'formal)
                                            (> (length formal) 1))
                                        (cadr formal) "?"))
                             (fmode (if (and (pair? formal)
                                            (eq? (car formal) 'formal)
                                            (> (length formal) 2))
                                        (caddr formal) '-))
                             (ftype (if (and (pair? formal)
                                            (eq? (car formal) 'formal)
                                            (> (length formal) 3))
                                        (resolve-type-fully (cadddr formal) type-env)
                                        #f))
                             (actual (car as)))
                        ;; 1. Designator check for + and +-
                        (if (and (memq fmode '(+ +-))
                                 (not (is-designator? actual)))
                            (elab-error (string-append
                             "Semantic error: actual for '" fmode
                             "' parameter '" fname
                             "' must be a variable (designator), not an expression,"
                             " in call to '" proc-name
                             "' in module " mod-name ".")))
                        ;; 2. Type checking by mode
                        (if ftype
                            (let ((atype (static-type-of actual type-env)))
                              (if atype
                                  (let ((resolved-ftype
                                         (normalize-type
                                          (resolve-type-fully ftype type-env)))
                                        (resolved-atype
                                         (normalize-type
                                          (resolve-type-fully atype type-env))))
                                    ;; Open array formal: check element type
                                    (cond
                                     ((open-array-type? resolved-ftype)
                                      (let ((felem (open-array-elem-type
                                                    resolved-ftype))
                                            (aelem
                                             (cond
                                              ((array-type? resolved-atype)
                                               (array-elem-type resolved-atype))
                                              ((open-array-type? resolved-atype)
                                               (open-array-elem-type resolved-atype))
                                              (else #f))))
                                        (if aelem
                                            (let ((re-felem
                                                   (normalize-type
                                                    (resolve-type-fully felem type-env)))
                                                  (re-aelem
                                                   (normalize-type
                                                    (resolve-type-fully aelem type-env))))
                                              (if (memq fmode '(+ +-))
                                                  ;; Exact match for +/+-
                                                  (if (not (type-equal? re-felem re-aelem))
                                                      (elab-error (string-append
                                                       "Type error: exact type match required"
                                                       " for '" fmode
                                                       "' parameter '" fname
                                                       "' (element type "
                                                       (type->string re-felem)
                                                       " vs " (type->string re-aelem)
                                                       ") in call to '" proc-name
                                                       "' in module " mod-name ".")))
                                                  ;; Assignability for -
                                                  (let ((compat (assignment-compat
                                                                 re-felem re-aelem)))
                                                    (if (eq? compat 'error)
                                                        (elab-error (string-append
                                                         "Type error: element type "
                                                         (type->string re-aelem)
                                                         " is not assignable to "
                                                         (type->string re-felem)
                                                         " for parameter '" fname
                                                         "' in call to '" proc-name
                                                         "' in module " mod-name ".")))))))))
                                     ;; Non-open-array formal
                                     ((memq fmode '(+ +-))
                                      ;; Exact type match
                                      (if (not (type-equal? resolved-ftype resolved-atype))
                                          (elab-error (string-append
                                           "Type error: exact type match required"
                                           " for '" fmode
                                           "' parameter '" fname "' (expected "
                                           (type->string resolved-ftype)
                                           ", got " (type->string resolved-atype)
                                           ") in call to '" proc-name
                                           "' in module " mod-name "."))))
                                     ;; Input (-): assignability
                                     (else
                                      (let ((compat (assignment-compat
                                                     resolved-ftype resolved-atype)))
                                        (if (eq? compat 'error)
                                            (elab-error (string-append
                                             "Type error: " (type->string resolved-atype)
                                             " is not assignable to "
                                             (type->string resolved-ftype)
                                             " for parameter '" fname
                                             "' in call to '" proc-name
                                             "' in module " mod-name "."))))))))))
                        (loop (cdr fs) (cdr as)))))))))))

;;; ================================================================
;;; Formal initializer rejection — + and +- formals cannot have defaults
;;; ================================================================
;;; Called when registering procedure/task definitions.

(define (tc-check-formal-initializers! formals proc-name mod-name)
  ;; Currently the parser doesn't emit initializers on formals,
  ;; but this catches any future extension or hand-written S-expressions.
  ;; If a formal has more than 4 elements, the 5th is an initializer.
  (for-each
   (lambda (f)
     (if (and (pair? f) (eq? (car f) 'formal) (> (length f) 4))
         (let ((fmode (caddr f)) (fname (cadr f)))
           (if (memq fmode '(+ +-))
               (elab-error (string-append
                "Semantic error: '" fmode
                "' parameter '" fname
                "' cannot have a default initializer"
                " in procedure '" proc-name
                "' in module " mod-name "."))))))
   (if (and (pair? formals) (eq? (car formals) 'formals))
       (cdr formals)
       '())))

;;; ================================================================
;;; Per-statement type-check helpers
;;; ================================================================

(define (tc-var-decl! stmt type-env mod-name)
  (let ((var-key (sexp-name (get-var-decl-name stmt)))
        (var-name (sexp-name (get-var-decl-name stmt)))
        (resolved (resolve-type-fully (get-var-decl-type stmt) type-env)))
    ;; Ghost-only type enforcement.
    ;; set-type is runtime (bitmask, LRM §5.5), not ghost-only.
    (if (seq-type? resolved)
        (elab-error (string-append
         "Semantic error: type '" (type->string resolved)
         "' may only be used in ghost declarations, not for variable '"
         var-name "' in module " mod-name ".")))
    (let ((existing (env-lookup-local type-env var-key)))
      (if (and existing (not (pre-bound? existing)))
          (elab-error (string-append
           "Semantic error: duplicate declaration of '" var-name
           "' in same scope in module " mod-name "."))))
    (env-bind! type-env var-key resolved)))

(define (tc-var-decl-init! stmt type-env mod-name)
  (let* ((var-key (sexp-name (get-var-decl-name stmt)))
         (var-name (sexp-name (get-var-decl-name stmt)))
         (var-type (resolve-type-fully (get-var-decl-type stmt) type-env))
         (init-val (get-var-decl-init-expr stmt)))
    (let ((existing (env-lookup-local type-env var-key)))
      (if (and existing (not (pre-bound? existing)))
          (elab-error (string-append
           "Semantic error: duplicate declaration of '" var-name
           "' in same scope in module " mod-name "."))))
    (env-bind! type-env var-key var-type)
    (check-range-init! var-name var-type init-val mod-name)))

;; Check that a type has decidable equality — reject process/channel types.
;; Used for ghost set elements and ghost map keys.
(define (check-decidable-eq! ty context-name mod-name)
  (if (and (pair? ty)
           (memq (car ty) '(process-type channel-type)))
      (elab-error (string-append
       "Semantic error: " context-name " requires decidable equality"
       " in module " mod-name
       ". Process and channel types do not have decidable equality."))))

(define (tc-ghost-var-decl! stmt type-env mod-name)
  (let ((resolved (resolve-type-fully (get-var-decl-type stmt) type-env)))
    ;; Enforce decidable equality on set elements and map keys
    (if (and (pair? resolved) (eq? (car resolved) 'set-type))
        (check-decidable-eq! (cadr resolved) "ghost set element type" mod-name))
    (if (and (pair? resolved) (eq? (car resolved) 'map-type))
        (check-decidable-eq! (cadr resolved) "ghost map key type" mod-name))
    (env-bind! type-env (sexp-name (get-var-decl-name stmt)) (list 'ghost-info resolved))))

(define (tc-ghost-var-decl-init! stmt type-env mod-name)
  (let ((resolved (resolve-type-fully (get-var-decl-type stmt) type-env)))
    ;; Enforce decidable equality on set elements and map keys
    (if (and (pair? resolved) (eq? (car resolved) 'set-type))
        (check-decidable-eq! (cadr resolved) "ghost set element type" mod-name))
    (if (and (pair? resolved) (eq? (car resolved) 'map-type))
        (check-decidable-eq! (cadr resolved) "ghost map key type" mod-name))
    (env-bind! type-env (sexp-name (get-var-decl-name stmt)) (list 'ghost-info resolved))))

;; Type-inferred variable: (var-decl-infer "name" init-expr)
;; Uses static-type-of to determine the variable's type from its initializer.
;; Infrastructure for future parser support (var x := expr).
(define (tc-var-decl-infer! stmt type-env mod-name)
  (let* ((var-key (sexp-name (get-var-decl-name stmt)))
         (var-name (sexp-name (get-var-decl-name stmt)))
         (init-expr (get-var-decl-type stmt))
         (inferred (static-type-of init-expr type-env)))
    (if (not inferred)
        (elab-warning (string-append
         "Cannot infer type for variable '" var-name
         "' from initializer in module " mod-name
         ". Consider an explicit type annotation."))
        (begin
          (check-expr-names! init-expr type-env mod-name)
          (let ((existing (env-lookup-local type-env var-key)))
            (if (and existing (not (pre-bound? existing)))
                (elab-error (string-append
                 "Semantic error: duplicate declaration of '" var-name
                 "' in same scope in module " mod-name "."))))
          (env-bind! type-env var-key inferred)))))

;; #16: Check if an expression uses enum/bool values in arithmetic
(define (check-enum-arith! expr type-env mod-name)
  (if (pair? expr)
      (let ((tag (car expr)))
        (case tag
          ((+ - * / % ** << >>
            add sub mul div mod exp lshift rshift)
           ;; Check each operand for enum or bool type
           (for-each (lambda (operand)
             (let ((otype (static-type-of operand type-env)))
               (if otype
                   (let ((resolved (resolve-type-fully otype type-env)))
                     (cond
                      ((enum-type? resolved)
                       (let ((oname (expr->simple-name operand)))
                         (elab-error (string-append
                           "Type error: enum value"
                           (if oname (string-append " '" oname "'") "")
                           " used in arithmetic expression in module "
                           mod-name ". Use ord() to convert to integer."))))
                      ((bool-type? resolved)
                       (let ((oname (expr->simple-name operand)))
                         (elab-error (string-append
                           "Type error: boolean value"
                           (if oname (string-append " '" oname "'") "")
                           " used in arithmetic expression in module "
                           mod-name ". Use b2i() to convert to integer.")))))))))
             (cdr expr)))
          (else #f)))))

(define (tc-assign! stmt type-env mod-name)
  ;; Check intrinsic argument types in RHS (b2i/i2b)
  (let ((rhs (get-assign-rhs stmt)))
    (if (and (pair? rhs) (eq? (car rhs) 'apply))
        (let* ((callee (cadr rhs))
               (pn (cond ((symbol? callee) callee)
                         ((string? callee) (string->symbol callee))
                         ((and (pair? callee) (memq (car callee) '(ident id)))
                          (cadr callee))
                         (else #f))))
          (if pn (tc-intrinsic-args! pn (cddr rhs) type-env mod-name)))))
  ;; Issue #11: check field-access/member-access for nonexistent record fields
  (let ((chk-field (lambda (e)
    (if (and (pair? e) (memq (car e) '(field-access member-access)))
        (let* ((base (cadr e))
               (fname-raw (caddr e))
               (fname (sexp-name fname-raw))
               (fkey fname)
               (bkey (expr->simple-symbol base))
               (btype-raw (if bkey (env-lookup type-env bkey) #f))
               (btype (if btype-raw (resolve-type-fully btype-raw type-env) #f)))
          (if (and fkey btype (record-type? btype))
              (let floop ((fs (record-fields btype)))
                (if (null? fs)
                    (elab-error (string-append
                      "Semantic error: record type has no field '"
                      fname "' in module " mod-name "."))
                    (if (and (pair? (car fs)) (eq? (car (car fs)) 'field)
                             (eq? (sexp-name (cadr (car fs))) fkey))
                        #f
                        (floop (cdr fs)))))))))))
    (chk-field (get-assign-lhs stmt))
    (chk-field (get-assign-rhs stmt)))
  (let* ((lhs-name (expr->simple-name (get-assign-lhs stmt)))
         (lhs-key lhs-name)
         (rhs-name (expr->simple-name (get-assign-rhs stmt)))
         (rhs-key rhs-name)
         (rhs-expr (get-assign-rhs stmt)))
    (if lhs-name
        (let ((lhs-info (env-lookup type-env lhs-key)))
          (if (not lhs-info)
              (elab-error (string-append
               "Semantic error: undeclared identifier '" lhs-name
               "' in assignment in module " mod-name "."))
              (begin
                ;; Ghost-to-real check
                (if rhs-key
                    (let ((rhs-info (env-lookup type-env rhs-key)))
                      (if (and (is-ghost? rhs-info) (not (is-ghost? lhs-info)))
                          (elab-error (string-append
                           "Semantic error: ghost variable '" rhs-name
                           "' used in non-ghost assignment to '" lhs-name
                           "' in module " mod-name
                           ". Ghost state must not flow into real computation.")))))
                ;; #16: enum in arithmetic warning
                (check-enum-arith! rhs-expr type-env mod-name)
                ;; #9: Negative constant to nat check
                ;; Covers: bare negative number, (- (int-lit N)), (neg (int-lit N)),
                ;; (- N), (int-lit -N)
                (let ((is-neg-const
                       (or (and (number? rhs-expr) (< rhs-expr 0))
                           (and (pair? rhs-expr) (memq (car rhs-expr) '(- neg))
                                (pair? (cdr rhs-expr))
                                (null? (cddr rhs-expr))  ;; unary
                                (let ((arg (cadr rhs-expr)))
                                  (and (number? arg) (> arg 0))))
                           (and (number? rhs-expr) (< rhs-expr 0)))))
                  (if is-neg-const
                      (let ((lt (unwrap-type lhs-info)))
                        (if (and lt (pair? lt)
                                 (or (eq? (car lt) 'nat-sugar-type)
                                     (eq? (car lt) 'nat-type)
                                     ;; New format: unsigned integer with ranges
                                     (and (eq? (car lt) 'integer)
                                          (not (caddr lt)))))
                            (elab-error (string-append
                             "Semantic error: negative value assigned to nat variable '"
                             lhs-name "' in module " mod-name
                             ". nat types cannot hold negative values."))))))
                ;; Check undeclared identifiers in RHS expression
                ;; Skip for bare (nondet) — underscore is legal in assign context
                (if (not (and (pair? rhs-expr)
                              (eq? (car rhs-expr) 'nondet)))
                    (check-expr-names! rhs-expr type-env mod-name))
                ;; Range check: if LHS is nat/int subrange, check if RHS
                ;; is a constant that overflows
                (let ((lt (unwrap-type lhs-info)))
                  (if lt (check-range-init! lhs-name
                           (resolve-type-fully lt type-env) rhs-expr mod-name)))
                ;; Type compatibility — works for all expressions, not just
                ;; simple names.  When RHS is a named var, look up its binding
                ;; (preserving port-info/ghost-info wrappers).  Otherwise, use
                ;; static-type-of to infer the expression's type.
                ;; Bare enum value check: if RHS is an unresolved identifier
                ;; and LHS is an enum type, suggest qualified syntax.
                (let ((lt-for-bare (resolve-type-fully (unwrap-type lhs-info) type-env)))
                  (if (and (enum-type? lt-for-bare)
                           rhs-key
                           (not (env-lookup type-env rhs-key))
                           (not (env-find-in-any-import type-env rhs-name)))
                      (elab-error (string-append
                       "Type error: bare identifier '" rhs-name
                       "' in assignment to enum variable '" lhs-name
                       "' in module " mod-name
                       ". Enum values must be qualified (e.g., "
                       (type->string lt-for-bare) "." rhs-name ")."))))
                (let ((rhs-type-raw
                       (if rhs-key
                           (env-lookup type-env rhs-key)
                           (static-type-of rhs-expr type-env))))
                  (if rhs-type-raw
                      (let* ((lt (resolve-type-fully (unwrap-type lhs-info) type-env))
                             (rt (resolve-type-fully
                                  (if rhs-key
                                      (unwrap-type rhs-type-raw)
                                      rhs-type-raw)
                                  type-env))
                             ;; Normalize for assignment-compat (legacy → unified)
                             (lt-n (normalize-type lt))
                             (rt-n (normalize-type rt))
                             (compat (cond
                                      ;; Structurally equal types are always OK
                                      ((equal? lt-n rt-n) 'ok)
                                      ;; Both must be concrete for compat check
                                      ((and (pair? lt-n) (pair? rt-n)
                                            (concrete-type? lt-n) (concrete-type? rt-n))
                                       (assignment-compat lt-n rt-n))
                                      ;; Unresolved types — skip check
                                      (else 'ok))))
                        (case compat
                          ((ok checked truncating) #f)
                          ((coerce) #f)
                          ((error)
                           (elab-error (string-append
                            "Type error: cannot assign "
                            (type->string rt) " to " (type->string lt)
                            " in module " mod-name "."))))
                        ;; Issue #1: warn on ring -> checked assignment
                        (if (and (pair? lt-n) (pair? rt-n)
                                 (or (bits-type? rt-n) (sbits-type? rt-n))
                                 (or (nat-type? lt-n) (int-type? lt-n)))
                            (begin
                              (display "WARNING: assigning ring type ")
                              (display (type->string rt))
                              (display " to checked type ")
                              (display (type->string lt))
                              (display " in module ") (display mod-name)
                              (display "; truncated values will not be caught.")
                              (newline)))
                        ;; #17: bits width narrowing warning
                        (if (and (pair? lt-n) (pair? rt-n)
                                 (bits-type? lt-n) (bits-type? rt-n))
                            (let ((lw (integer-width lt-n))
                                  (rw (integer-width rt-n)))
                              (if (and lw rw (number? lw) (number? rw) (< lw rw))
                                  (begin
                                    (display "WARNING: assignment narrows bits[")
                                    (display rw) (display "] to bits[")
                                    (display lw) (display "] in module ")
                                    (display mod-name)
                                    (display "; value will be truncated.")
                                    (newline)))))
                        ;; #10: enum cross-assignment check
                        (if (and (pair? lt) (pair? rt)
                                 (enum-type? lt) (enum-type? rt)
                                 (not (equal? lt rt)))
                            (elab-error (string-append
                             "Type error: cannot assign "
                             (type->string rt) " to " (type->string lt)
                             " in module " mod-name
                             ". Different enum types.")))
                        )))))))))

(define (tc-send! stmt type-env mod-name)
  ;; Check intrinsic argument types in send value (b2i/i2b)
  (let ((val-expr (get-send-val stmt)))
    (if (and (pair? val-expr) (eq? (car val-expr) 'apply))
        (let* ((callee (cadr val-expr))
               (pn (cond ((symbol? callee) callee)
                         ((string? callee) (string->symbol callee))
                         ((and (pair? callee) (memq (car callee) '(ident id)))
                          (cadr callee))
                         (else #f))))
          (if pn (tc-intrinsic-args! pn (cddr val-expr) type-env mod-name)))))
  ;; Issue #11: check field-access/member-access on value
  (let ((val-e (get-send-val stmt)))
    (if (and (pair? val-e) (memq (car val-e) '(field-access member-access)))
        (let* ((base (cadr val-e))
               (fname-raw (caddr val-e))
               (fname (sexp-name fname-raw))
               (fkey fname)
               (bkey (expr->simple-symbol base))
               (btype-raw (if bkey (env-lookup type-env bkey) #f))
               (btype (if btype-raw (resolve-type-fully btype-raw type-env) #f)))
          (if (and fkey btype (record-type? btype))
              (let floop ((fs (record-fields btype)))
                (if (null? fs)
                    (elab-error (string-append
                      "Semantic error: record type has no field '"
                      fname "' in module " mod-name "."))
                    (if (and (pair? (car fs)) (eq? (car (car fs)) 'field)
                             (eq? (sexp-name (cadr (car fs))) fkey))
                        #f
                        (floop (cdr fs)))))))))
  (let* ((send-port-expr (get-send-port stmt))
         (send-val-expr (get-send-val stmt))
         (chan-name (expr->simple-name send-port-expr))
         (chan-key (expr->simple-symbol send-port-expr))
         (val-name (expr->simple-name send-val-expr))
         (val-key (expr->simple-symbol send-val-expr)))
    (if chan-key
        (let ((chan-info (env-lookup type-env chan-key)))
          (if (not chan-info)
              (elab-error (string-append
               "Semantic error: undeclared channel or port '" chan-name
               "' in send in module " mod-name "."))
              (begin
                (let ((dir (port-dir chan-info)))
                  (if (and dir (or (eq? dir '-) (equal? dir "-")))
                      (elab-error (string-append
                       "Semantic error: cannot send on input port '"
                       chan-name "' in module " mod-name
                       ". Input ports (-) only support receive (?)."))))
                ;; Check undeclared identifiers in value expression
                ;; Skip for bare (nondet) — underscore is legal in send context
                (if (not (and (pair? send-val-expr)
                              (eq? (car send-val-expr) 'nondet)))
                    (check-expr-names! send-val-expr type-env mod-name))
                ;; Type compatibility — use static-type-of for non-simple expressions
                (let ((val-type-raw
                       (if val-key
                           (env-lookup type-env val-key)
                           (static-type-of send-val-expr type-env))))
                  (if val-type-raw
                      (let ((ct (resolve-type-fully (unwrap-type chan-info) type-env))
                            (vt (resolve-type-fully
                                 (if val-key
                                     (unwrap-type val-type-raw)
                                     val-type-raw)
                                 type-env)))
                        (check-send-type! chan-name ct
                                          (or val-name "(expression)")
                                          vt mod-name
                                          send-val-expr))))))))))

(define (tc-recv! stmt type-env mod-name)
  (let ((chan-name (expr->simple-name (get-recv-port stmt)))
        (chan-key (expr->simple-symbol (get-recv-port stmt)))
        (var-name (expr->simple-name (get-recv-var stmt)))
        (var-key (expr->simple-symbol (get-recv-var stmt))))
    ;; Check channel is declared
    (if (not chan-key) #f
        (let ((chan-info (env-lookup type-env chan-key)))
          (if (not chan-info)
              (elab-error (string-append
               "Semantic error: undeclared channel or port '" chan-name
               "' in receive in module " mod-name "."))
              (begin
                ;; Direction check: cannot receive on output port
                (let ((dir (port-dir chan-info)))
                  (if (and dir (or (eq? dir '+) (equal? dir "+")))
                      (elab-error (string-append
                       "Semantic error: cannot receive on output port '"
                       chan-name "' in module " mod-name
                       ". Output ports (+) only support send (!)."))))
                ;; Type compatibility: channel data type vs variable type
                (if (and var-key chan-info)
                    (let ((var-info (env-lookup type-env var-key)))
                      (if var-info
                          (let ((ct (resolve-type-fully
                                     (unwrap-type chan-info) type-env))
                                (vt (resolve-type-fully
                                     (unwrap-type var-info) type-env)))
                            ;; Strict width check: bits[N] into bits[M] where N≠M
                            (if (and (not (equal? ct vt))
                                     (pair? ct) (pair? vt)
                                     (bits-type? ct) (bits-type? vt)
                                     (let ((cw (if (eq? (car ct) 'integer)
                                                   (integer-width ct)
                                                   (if (number? (cadr ct)) (cadr ct) #f)))
                                           (vw (if (eq? (car vt) 'integer)
                                                   (integer-width vt)
                                                   (if (number? (cadr vt)) (cadr vt) #f))))
                                       (and cw vw (number? cw) (number? vw)
                                            (not (= cw vw)))))
                                (elab-error (string-append
                                 "Type error: receiving " (type->string ct)
                                 " from port '" chan-name
                                 "' into variable '" var-name
                                 "' of type " (type->string vt)
                                 " — width mismatch.")))
                            (let ((compat (cond
                                            ((equal? ct vt) 'ok)
                                            ((and (pair? ct) (pair? vt)
                                                  (concrete-type? ct)
                                                  (concrete-type? vt))
                                             (assignment-compat vt ct))
                                            (else 'ok))))
                              (case compat
                                ((ok coerce) #f)
                                ((checked)
                                 ;; For recv: if channel type doesn't fit in var
                                 (if (and (concrete-type? ct) (concrete-type? vt)
                                          (not (subtype? ct vt)))
                                     (elab-error (string-append
                                      "Type error: receiving "
                                      (type->string ct) " from port '"
                                      chan-name "' into variable '"
                                      var-name "' of type "
                                      (type->string vt) " — type mismatch."))))
                                ((truncating)
                                 (elab-error (string-append
                                  "Type error: receiving "
                                  (type->string ct)
                                  " from port " chan-name
                                  " into variable '" var-name
                                  "' of type " (type->string vt)
                                  " would truncate in module "
                                  mod-name ".")))
                                ((error)
                                 (elab-error (string-append
                                  "Type error: port type "
                                      (type->string ct)
                                      " is not compatible with variable type "
                                      (type->string vt) " in receive from "
                                      chan-name " in module "
                                      mod-name ".")))))))))))))))

(define (tc-selection! stmt type-env mod-name)
  (for-each
   (lambda (g)
     (cond
       ((and (pair? g) (memq (car g) '(else-guard else)))
        (let ((branch-env (make-env type-env)))
          (type-check-chp! (cdr g) branch-env mod-name)))
       ((pair? g)
        ;; Bare-pair guard: (expr body...)
        (let ((branch-env (make-env type-env)))
          (check-guard-expr! (car g) type-env mod-name)
          (type-check-chp! (cdr g) branch-env mod-name)))))
   (cdr stmt)))

(define (tc-par! stmt type-env mod-name)
  (for-each
   (lambda (branch)
     (let ((par-env (make-env type-env)))
       (if (pair? branch)
           (type-check-chp! (list branch) par-env mod-name))))
   (cdr stmt)))

;; Bind procedure/task formal parameters into the type environment.
;; formals is (formals (formal NAME DIR TYPE [DEFAULT]) ...)
(define (tc-bind-formals! env formals-node)
  (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
      (for-each
       (lambda (f)
         (if (and (pair? f) (eq? (car f) 'formal) (> (length f) 3))
             (let ((fkey  (sexp-name (cadr f)))  ;; string key
                   (ftype (cadddr f)))
               (env-bind! env fkey ftype))))
       (cdr formals-node))))

(define (tc-chp-proc-def! stmt type-env mod-name)
  (let* ((name     (sexp-name (cadr stmt)))
         (name-key name)
         (formals (caddr stmt))
         (ret-type (cadddr stmt)) (body (car (cddddr stmt)))
         (proc-env (make-env type-env)))
    (env-bind! type-env name-key `(proc-def ,name ,formals ,ret-type ,body))
    (tc-bind-formals! proc-env formals)
    (tc-check-formal-initializers! formals name mod-name)
    (check-proc-body-blocking! body name mod-name type-env)
    (type-check-chp! (list body) proc-env mod-name)))

(define (tc-chp-task-def! stmt type-env mod-name)
  (let* ((name     (sexp-name (cadr stmt)))
         (name-key name)
         (formals (caddr stmt))
         (ret-type (cadddr stmt)) (body (car (cddddr stmt)))
         (task-env (make-env type-env)))
    (env-bind! type-env name-key `(task-def ,name ,formals ,ret-type ,body))
    (tc-bind-formals! task-env formals)
    (tc-check-formal-initializers! formals name mod-name)
    (type-check-chp! (list body) task-env mod-name)))

(define (tc-block! stmt type-env mod-name)
  (let* ((block-env (make-env type-env))
         (decls (cdr (cadr stmt))) (body (cdr (caddr stmt))))
    (for-each
     (lambda (d)
       (if (pair? d)
           (case (car d)
             ((var-decl)
              (env-bind! block-env (sexp-name (get-var-decl-name d)) (resolve-type-fully (get-var-decl-type d) block-env)))
             ((var-decl-init)
              (let* ((vk (sexp-name (get-var-decl-name d)))
                     (vn (sexp-name (get-var-decl-name d)))
                     (vt (resolve-type-fully (get-var-decl-type d) block-env)))
                (env-bind! block-env vk vt)
                (check-range-init! vn vt (get-var-decl-init-expr d) mod-name)))
             ((ghost-var-decl)
              (env-bind! block-env (sexp-name (get-var-decl-name d))
                         (list 'ghost-info (resolve-type-fully (get-var-decl-type d) block-env))))
             ((ghost-var-decl-init)
              (env-bind! block-env (sexp-name (get-var-decl-name d))
                         (list 'ghost-info (resolve-type-fully (get-var-decl-type d) block-env))))
             ((chp-proc-def)
              (let* ((nk (sexp-name (cadr d)))
                     (nm nk)
                     (fm (caddr d)) (rt (cadddr d))
                     (bd (car (cddddr d))) (pe (make-env block-env)))
                (env-bind! block-env nk `(proc-def ,nm ,fm ,rt ,bd))
                (tc-bind-formals! pe fm)
                (check-proc-body-blocking! bd nm mod-name block-env)
                (type-check-chp! (list bd) pe mod-name)))
             ((chp-task-def)
              (let* ((nk (sexp-name (cadr d)))
                     (nm nk)
                     (fm (caddr d)) (rt (cadddr d))
                     (bd (car (cddddr d))) (te (make-env block-env)))
                (env-bind! block-env nk `(task-def ,nm ,fm ,rt ,bd))
                (tc-bind-formals! te fm)
                (type-check-chp! (list bd) te mod-name)))
             (else #f))))
     decls)
    (type-check-chp! body block-env mod-name)))

;;; ================================================================
;;; type-check-chp! — dispatch to per-statement helpers
;;; ================================================================

;; Pre-bound sentinel: marks names bound by pass 1 so that
;; the duplicate-declaration check in pass 2 can distinguish
;; "already seen in this scope" from "pre-bound by pass 1".
(define *pre-bound-tag* '(pre-bound))

(define (pre-bound? x) (eq? x *pre-bound-tag*))

;; Pass 1: walk all statements and bind declaration names.
;; Only binds — no expression checking, no body recursion.
(define (tc-prebind-declarations! stmts type-env)
  (for-each
   (lambda (stmt)
     (if (pair? stmt)
         (case (car stmt)
           ((var-decl)
            (let ((k (sexp-name (get-var-decl-name stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((var1)
            (let* ((decl (cadr stmt))
                   (k (sexp-name (cadr decl))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((var-decl-init)
            (let ((k (sexp-name (get-var-decl-name stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((var-decl-infer)
            (let ((k (sexp-name (get-var-decl-name stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((type-def)
            (let ((k (sexp-name (get-type-def-name stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((const-def)
            (let ((k (sexp-name (get-const-def-name stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((const)
            (let ((k (sexp-name (cadr stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((ghost-var-decl ghost-var-decl-init)
            (let ((k (sexp-name (get-var-decl-name stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((chp-proc-def func-def)
            (let ((k (sexp-name (cadr stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ((chp-task-def task-def)
            (let ((k (sexp-name (cadr stmt))))
              (if (not (env-lookup-local type-env k))
                  (env-bind! type-env k *pre-bound-tag*))))
           ;; seq/sequence: scan nested declarations too
           ((seq sequence)
            (tc-prebind-declarations! (cdr stmt) type-env))
           (else #f))))
   stmts))

(define (type-check-chp! stmts type-env mod-name)
  ;; Pass 1: pre-bind all declarations visible in this scope
  (tc-prebind-declarations! stmts type-env)
  ;; Pass 2: full type checking with all names in scope
  (for-each
   (lambda (stmt)
     (if (pair? stmt)
         (case (car stmt)
           ;; var-decl: register type + duplicate check
           ((var-decl) (tc-var-decl! stmt type-env mod-name))
           ;; var1: same as var-decl (elaborator uses var1 format)
           ((var1)
            (let* ((decl (cadr stmt))
                   (id-node (cadr decl))
                   (var-key (sexp-name id-node))
                   (ty (caddr decl))
                   (resolved (resolve-type-fully ty type-env)))
              (env-bind! type-env var-key resolved)))
           ;; var-decl-init: register type + init checks
           ((var-decl-init) (tc-var-decl-init! stmt type-env mod-name))
           ;; assign: delegate to tc-assign! for full checking
           ((assign) (tc-assign! stmt type-env mod-name))
           ;; send: delegate to tc-send! for full checking
           ((send)   (tc-send! stmt type-env mod-name))
           ;; recv: delegate to tc-recv! for direction + type checking
           ((recv)   (tc-recv! stmt type-env mod-name))
           ;; var-decl-infer: type-inferred variable (future parser support)
           ((var-decl-infer) (tc-var-decl-infer! stmt type-env mod-name))
           ;; seq/sequence: recurse
           ((seq sequence) (type-check-chp! (cdr stmt) type-env mod-name))
           ;; loop/do/nondet-do: introduces a new scope (vars inside don't leak)
           ((loop do nondet-do)
            (let ((loop-env (make-env type-env)))
              (type-check-chp! (cdr stmt) loop-env mod-name)))
           ;; counted-loop: runtime loop, introduces scope for loop var
           ((counted-loop)
            (let ((loop-env (make-env type-env)))
              ;; Register loop variable as nat (read-only, scoped)
              (env-bind! loop-env (sexp-name (cadr stmt)) '(integer #f #f () ()))
              (type-check-chp! (cdddr stmt) loop-env mod-name)))
           ;; sel/det-sel/ndet-sel/if/nondet-if: each guard branch has its own scope
           ((sel det-sel ndet-sel if nondet-if)
            (for-each
             (lambda (g)
               (cond
                 ((and (pair? g) (memq (car g) '(else-guard else)))
                  (let ((branch-env (make-env type-env)))
                    (type-check-chp! (cdr g) branch-env mod-name)))
                 ((pair? g)
                  ;; Bare-pair guard: (expr body...)
                  (let ((branch-env (make-env type-env)))
                    (check-guard-expr! (car g) type-env mod-name)
                    (type-check-chp! (cdr g) branch-env mod-name)))))
             (cdr stmt)))
           ;; par/parallel: each parallel branch has its own scope
           ((par parallel)
            (for-each
             (lambda (branch)
               (let ((par-env (make-env type-env)))
                 (if (pair? branch)
                     (type-check-chp! (list branch) par-env mod-name))))
             (cdr stmt)))
           ;; abort: no type checking needed
           ((abort) #f)
           ;; simple-if: type-check guard and body
           ((simple-if)
            (let ((if-env (make-env type-env)))
              (check-guard-expr! (cadr stmt) type-env mod-name)
              (type-check-chp! (cddr stmt) if-env mod-name)))
           ;; assert: check the expression is valid
           ((assert) #f)
           ;; print/skip/ghost-assign: pass through
           ((print skip ghost-assign) #f)
           ;; New format tags that need no type checking
           ((nondet-do) #f)
           ;; ghost var declarations: register type + decidable-equality check
           ((ghost-var-decl) (tc-ghost-var-decl! stmt type-env mod-name))
           ((ghost-var-decl-init) (tc-ghost-var-decl-init! stmt type-env mod-name))
           ;; chp-proc-def: nested procedure declaration in CHP scope.
           ;; Register in env and check body with blocking restriction.
           ((chp-proc-def)
            (tc-chp-proc-def! stmt type-env mod-name))
           ((chp-task-def)
            (tc-chp-task-def! stmt type-env mod-name))
           ;; Inner-scope type-def: register type in local scope
           ((type-def)
            (let ((name     (sexp-name (get-type-def-name stmt)))
                  (name-key (sexp-name (get-type-def-name stmt)))
                  (texpr (get-type-def-type stmt)))
              (env-bind! type-env name-key `(type-def ,name ,texpr))))
           ;; Inner-scope const-def: evaluate and register
           ((const-def)
            (let* ((name     (sexp-name (get-const-def-name stmt)))
                   (name-key (sexp-name (get-const-def-name stmt)))
                   (val (eval-const (get-const-def-expr stmt) type-env)))
              (env-bind! type-env name-key `(const-def ,name ,val))))
           ;; Parser-format const: (const (id NAME) EXPR) — inside var-blocks
           ((const)
            (let* ((name-key (sexp-name (cadr stmt)))
                   (name     (symbol->string name-key))
                   (val (eval-const (caddr stmt) type-env)))
              (env-bind! type-env name-key `(const-def ,name ,val))))
           ;; func-def in var-block: same as chp-proc-def
           ((func-def)
            (let* ((name     (sexp-name (cadr stmt)))
                   (name-key name)
                   (formals (caddr stmt))
                   (ret-type (cadddr stmt))
                   (body (if (> (length stmt) 4) (car (cddddr stmt)) '()))
                   (proc-env (make-env type-env)))
              (env-bind! type-env name-key
                         `(proc-def ,name ,formals ,ret-type ,body))
              (check-proc-body-blocking! body name mod-name type-env)
              (type-check-chp! (list body) proc-env mod-name)))
           ;; task-def in var-block: same as chp-task-def
           ((task-def)
            (let* ((name     (sexp-name (cadr stmt)))
                   (name-key name)
                   (formals (caddr stmt))
                   (ret-type (cadddr stmt))
                   (body (if (> (length stmt) 4) (car (cddddr stmt)) '()))
                   (task-env (make-env type-env)))
              (env-bind! type-env name-key
                         `(task-def ,name ,formals ,ret-type ,body))
              (type-check-chp! (list body) task-env mod-name)))
           ;; chp-block: begin...end statement block — new scope
           ;; for variables declared inside (M3-style)
           ((chp-block)
            (let ((block-env (make-env type-env)))
              (type-check-chp! (cdr stmt) block-env mod-name)))

           ;; M3-style nested block: (block (decls ...) (body ...))
           ;; Push environment, process declarations, check body, pop.
           ((block)
            (let* ((block-env (make-env type-env))
                   (decls (cdr (cadr stmt)))
                   (body  (cdr (caddr stmt))))
              ;; Process declarations
              (for-each
               (lambda (d)
                 (if (pair? d)
                     (case (car d)
                       ((var-decl)
                        (env-bind! block-env (sexp-name (get-var-decl-name d))
                                   (resolve-type-fully (get-var-decl-type d) block-env)))
                       ((var-decl-init)
                        (let* ((vk (sexp-name (get-var-decl-name d)))
                               (vn (sexp-name (get-var-decl-name d)))
                               (var-type (resolve-type-fully (get-var-decl-type d) block-env)))
                          (env-bind! block-env vk var-type)
                          (check-range-init! vn var-type (get-var-decl-init-expr d) mod-name)))
                       ((ghost-var-decl)
                        (env-bind! block-env (sexp-name (get-var-decl-name d))
                                   (list 'ghost-info (resolve-type-fully (get-var-decl-type d) block-env))))
                       ((ghost-var-decl-init)
                        (let ((var-type (resolve-type-fully (get-var-decl-type d) block-env)))
                          (env-bind! block-env (sexp-name (get-var-decl-name d)) var-type)))
                       ((var-decl-infer)
                        (tc-var-decl-infer! d block-env mod-name))
                       ((chp-proc-def)
                        (let* ((nk   (sexp-name (cadr d)))
                               (name nk)
                               (formals (caddr d))
                               (ret-type (cadddr d))
                               (body-d (car (cddddr d)))
                               (proc-env (make-env block-env)))
                          (env-bind! block-env nk
                                     `(proc-def ,name ,formals ,ret-type ,body-d))
                          (check-proc-body-blocking! body-d name mod-name block-env)
                          (type-check-chp! (list body-d) proc-env mod-name)))
                       ((chp-task-def)
                        (let* ((nk   (sexp-name (cadr d)))
                               (name nk)
                               (formals (caddr d))
                               (ret-type (cadddr d))
                               (body-d (car (cddddr d)))
                               (task-env (make-env block-env)))
                          (env-bind! block-env nk
                                     `(task-def ,name ,formals ,ret-type ,body-d))
                          (type-check-chp! (list body-d) task-env mod-name)))
                       (else #f))))
               decls)
              ;; Check body
              (type-check-chp! body block-env mod-name)))

           ;; Method call: (method-call obj method-name args ...)
           ;; Resolve the method against the process type's method table.
           ((method-call)
            (let* ((obj-expr (cadr stmt))
                   (method-name (caddr stmt))
                   (obj-key (expr->simple-symbol obj-expr))
                   (obj-type (if obj-key
                                 (resolve-type-fully
                                  (or (env-lookup type-env obj-key) '())
                                  type-env)
                                 #f)))
              ;; If we can resolve the object's type, check method exists
              (if (and obj-type (pair? obj-type)
                       (eq? (car obj-type) 'process-type))
                  (let ((methods (find-process-methods obj-type)))
                    (if (not (assoc method-name methods))
                        (elab-error (string-append
                         "Semantic error: process type has no method '"
                         method-name "' in module " mod-name ".")))))))

           ;; call/apply: type-check parameter modes at call site
           ((call apply)
            (tc-call-site! stmt type-env mod-name)
            ;; Check return-value consumption: a function procedure
            ;; (one with a return type) must have its return value
            ;; assigned.  Calling it as a bare statement is an error.
            ;; Use _ := f(x) to discard explicitly.
            (let* ((raw-name (cadr stmt))
                   (proc-key (cond
                              ((symbol? raw-name) raw-name)
                              ((string? raw-name) (string->symbol raw-name))
                              ((and (pair? raw-name) (memq (car raw-name) '(ident id)))
                               (cadr raw-name))
                              (else #f)))
                   (proc-name proc-key)
                   (proc-def (if proc-key (env-lookup type-env proc-key) #f)))
              (if (and proc-def (pair? proc-def)
                       (memq (car proc-def) '(proc-def task-def))
                       ;; proc-def: (proc-def name formals ret-type body)
                       ;; Function procedure: ret-type is non-void
                       (let ((rt (cadddr proc-def)))
                         (and (not (null? rt))
                              (not (and (pair? rt)
                                        (eq? (car rt) 'void-type))))))
                  (if proc-name
                      (elab-error (string-append
                       "Semantic error: return value of function '"
                       proc-name "' must be consumed in module "
                       mod-name ". Use _ := " proc-name
                       "(...) to discard explicitly."))))))

           (else #f))))
   stmts))

;; Blocking-operation check: procedure bodies cannot contain
;; send/recv/probe operations. Tasks have no such restriction.
;; This enforces the procedure/task distinction at elaboration time.
(define (check-proc-body-blocking! stmt proc-name mod-name . opt-env)
  (let ((env (if (pair? opt-env) (car opt-env) #f)))
  (if (pair? stmt)
      (case (car stmt)
        ((send)
         (elab-error (string-append
          "Semantic error: procedure '" proc-name
          "' contains a send operation. Procedures cannot block on channels;"
          " use a task instead.")))
        ((recv)
         (elab-error (string-append
          "Semantic error: procedure '" proc-name
          "' contains a receive operation. Procedures cannot block on channels;"
          " use a task instead.")))
        ((probe)
         (elab-error (string-append
          "Semantic error: procedure '" proc-name
          "' contains a probe operation. Procedures cannot block; use a task.")))
        ;; Recurse through compound forms
        ((seq sequence chp-block)
         (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name env))
                   (cdr stmt)))
        ;; M3-style block: check both decls and body
        ((block)
         (let ((decls (cdr (cadr stmt)))
               (body  (cdr (caddr stmt))))
           ;; Check procedure/task bodies inside block decls
           (for-each
            (lambda (d)
              (if (and (pair? d) (eq? (car d) 'chp-proc-def))
                  (check-proc-body-blocking! (car (cddddr d)) (cadr d) mod-name env))
              ;; Tasks in a procedure's block are errors — they can block
              (if (and (pair? d) (eq? (car d) 'chp-task-def))
                  (elab-error (string-append
                   "Semantic error: procedure '" proc-name
                   "' contains a task declaration '" (cadr d)
                   "'. Tasks cannot be declared inside procedures."))))
            decls)
           ;; Check body statements
           (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name env))
                     body)))
        ((loop do nondet-do counted-loop)
         (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name env))
                   (cdr stmt)))
        ((sel det-sel ndet-sel if nondet-if)
         (for-each (lambda (g)
                     (if (and (pair? g)
                              (not (memq (car g) '(else-guard else))))
                         (for-each (lambda (s)
                                     (check-proc-body-blocking! s proc-name mod-name env))
                                   (cdr g))))
                   (cdr stmt)))
        ((simple-if)
         (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name env))
                   (cddr stmt)))
        ;; call/apply: if calling a task from a procedure, reject
        ((call apply)
         (let* ((raw-name (cadr stmt))
                (called-name (cond
                              ((symbol? raw-name) raw-name)
                              ((string? raw-name) (string->symbol raw-name))
                              ((and (pair? raw-name) (memq (car raw-name) '(ident id)))
                               (cadr raw-name))
                              (else #f)))
                (callee-def (if (and env called-name)
                                (env-lookup env called-name) #f)))
           (if (and callee-def (pair? callee-def)
                    (eq? (car callee-def) 'task-def))
               (elab-error (string-append
                "Semantic error: procedure '" proc-name
                "' calls task '" (or called-name "?")
                "' in module " mod-name
                ". Procedures cannot call tasks; tasks may block.")))
           (for-each (lambda (a) (check-proc-body-blocking! a proc-name mod-name env))
                     (cddr stmt))))
        (else #f)))))

;; Resolve a type fully: follow named-type references to concrete types
;; Unwrap (int-lit N) → N in type bounds so subtype? works.
;; In the new AST format, literals are bare numbers already.
(define (unwrap-lit x)
  (cond
   ((number? x) x)
   (else x)))

(define (resolve-type-fully ty env)
  (let ((resolved (resolve-type-inner ty env)))
    ;; Post-process: unwrap (int-lit N) in type bounds
    (cond
     ;; New unified integer: (integer branded? signed? width ranges)
     ((and (pair? resolved) (eq? (car resolved) 'integer))
      (let* ((branded (cadr resolved))
             (signed  (caddr resolved))
             (width   (cadddr resolved))
             (ranges  (car (cddddr resolved))))
        `(integer ,branded ,signed
                  ,(unwrap-lit width)
                  ,(if (pair? ranges) (map unwrap-lit ranges) ranges))))
     ;; Legacy type tags
     ((and (pair? resolved)
           (memq (car resolved) '(nat-type int-type nat-sugar-type)))
      (cons (car resolved) (map unwrap-lit (cdr resolved))))
     ((and (pair? resolved) (eq? (car resolved) 'bits-type))
      (list 'bits-type (unwrap-lit (cadr resolved))))
     ((and (pair? resolved) (eq? (car resolved) 'sbits-type))
      (list 'sbits-type (unwrap-lit (cadr resolved))))
     ;; New boolean/string
     ((and (pair? resolved) (memq (car resolved) '(boolean string)))
      resolved)
     (else resolved))))

(define (resolve-type-inner ty env)
  (cond
   ((not (pair? ty)) ty)
   ((named-type? ty)
    (let ((v (env-lookup env (named-type-name ty))))
      (cond
       ((not v) ty)
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ((concrete-type? v) v)
       (else ty))))
   ((qualified-type? ty)
    (let* ((intf (qualified-type-intf ty))
           (member (qualified-type-name ty)))
      (check-qualified-import! env intf member)
      (let ((v (env-lookup-qualified env intf member)))
        (cond
         ((not v)
          (let ((ir (or (env-lookup env intf)
                        (env-lookup-import env intf))))
            (cond
             ((not ir)
              (elab-error (string-append
               "Semantic error: interface '" (if (symbol? intf) (symbol->string intf) intf)
               "' not imported. Cannot access '"
               (if (symbol? intf) (symbol->string intf) intf) "."
               (if (symbol? member) (symbol->string member) member) "'."))
              ty)
             ((and (interface-record? ir)
                   (not (interface-record-lookup ir member)))
              (elab-error (string-append
               "Semantic error: '" (if (symbol? member) (symbol->string member) member)
               "' is not exported by interface '"
               (if (symbol? intf) (symbol->string intf) intf) "'."))
              ty)
             (else ty))))
         ((and (pair? v) (memq (car v) '(type-def type-opaque)))
          (resolve-type-fully (caddr v) env))
         ((concrete-type? v) v)
         (else ty)))))
   ;; (id name) — same as named-type (new AST format, symbol names)
   ((and (pair? ty) (eq? (car ty) 'id))
    (let* ((raw-name (get-id-name ty))
           (name raw-name)
           (v (env-lookup env name)))
      (cond
       ((not v) ty)
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ((and (pair? v) (eq? (car v) 'module))
        (elab-error (string-append
         "Type error: '" name "' is a module, not a type."))
        ty)
       ((interface-record? v)
        (elab-error (string-append
         "Type error: '" name
         "' is an interface, not a type. Use '"
         name ".T' to refer to a type declared in the interface."))
        ty)
       ((concrete-type? v) v)
       (else ty))))
   ;; Legacy: (ident "T") — same as named-type
   ((and (pair? ty) (memq (car ty) '(ident id)))
    (let* ((raw-name (cadr ty))
           (name raw-name)
           (v (env-lookup env name)))
      (cond
       ((not v) ty)
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ;; Module used as type — error
       ((and (pair? v) (eq? (car v) 'module))
        (elab-error (string-append
         "Type error: '" (cadr ty) "' is a module, not a type."))
        ty)
       ;; Interface-record used bare as type (without .T qualifier)
       ((interface-record? v)
        (elab-error (string-append
         "Type error: '" (cadr ty)
         "' is an interface, not a type. Use '"
         (cadr ty) ".T' to refer to a type declared in the interface."))
        ty)
       ((concrete-type? v) v)
       (else ty))))
   ;; (member-access expr field) — same as qualified-type (new AST format)
   ((and (pair? ty) (eq? (car ty) 'member-access))
    (let* ((intf-name (sexp-name (get-member-access-base ty)))
           (member-raw (get-member-access-field ty))
           (member member-raw))
      (check-qualified-import! env intf-name member)
      (let ((v (env-lookup-qualified env intf-name member)))
      (cond
       ((not v)
        (let ((ir (or (env-lookup env intf-name)
                      (env-lookup-import env intf-name))))
          (cond
           ((not ir)
            (elab-error (string-append
             "Semantic error: interface '" intf-name
             "' not imported. Cannot access '" intf-name "." member "'."))
            ty)
           ((and (interface-record? ir)
                 (not (interface-record-lookup ir member)))
            (elab-error (string-append
             "Semantic error: '" member "' is not exported by interface '"
             intf-name "'."))
            ty)
           (else ty))))
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ((concrete-type? v) v)
       (else ty)))))
   ;; Legacy: (field-access (ident "I") "T") — same as qualified-type
   ((and (pair? ty) (eq? (car ty) 'field-access))
    (let* ((intf-name (sexp-name (cadr ty)))
           (member (caddr ty)))
      (check-qualified-import! env intf-name member)
      (let ((v (env-lookup-qualified env intf-name member)))
      (cond
       ((not v)
        ;; Check if the interface exists but the member isn't found
        (let ((ir (or (env-lookup env intf-name)
                      (env-lookup-import env intf-name))))
          (cond
           ((not ir)
            (elab-error (string-append
             "Semantic error: interface '" intf-name
             "' not imported. Cannot access '" intf-name "." member "'."))
            ty)
           ((and (interface-record? ir)
                 (not (interface-record-lookup ir member)))
            (elab-error (string-append
             "Semantic error: '" member "' is not exported by interface '"
             intf-name "'."))
            ty)
           (else ty))))
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ((concrete-type? v) v)
       (else ty)))))
   ;; inst-type / inst-qualified-type: G(args).T — delegate to resolve-type
   ;; which handles generic instantiation
   ((and (pair? ty) (memq (car ty) '(inst-type inst-qualified-type)))
    (let ((resolved (resolve-type ty env)))
      (if (equal? resolved ty) ty
          (resolve-type-fully resolved env))))
   ;; instantiated-type: G(args) used as a type
   ((and (pair? ty) (eq? (car ty) 'instantiated-type))
    (resolve-type ty env))
   (else ty)))

;;; ================================================================
;;; Static type-of: compute the type of any expression from context
;;; ================================================================
;;;
;;; (static-type-of expr type-env)
;;; Returns a resolved type S-expression, or #f if undetermined.
;;; Pure query — NEVER calls elab-error or crashes.

(define (static-type-of expr type-env)
  (cond
   ;; New AST: bare literals
   ((number? expr) '(integer #f #t () ()))
   ((boolean? expr) '(boolean #f))
   ((string? expr)  '(string #f))
   ((not (pair? expr)) #f)
   (else
    (let ((tag (car expr)))
      (case tag
        ;; --- Identifier: look up in type environment ---
        ;; New AST: (id name) with symbol name
        ((id)
         (let* ((raw-name (get-id-name expr))
                (key (if (symbol? raw-name) raw-name (string->symbol raw-name)))
                (info (env-lookup type-env key)))
           (if (not info) #f
               (let ((unwrapped (unwrap-type info)))
                 (cond
                  ((and (pair? unwrapped) (eq? (car unwrapped) 'const-def))
                   (static-type-of (caddr unwrapped) type-env))
                  ((and (pair? unwrapped)
                        (memq (car unwrapped)
                              '(proc-def task-def func-def func-external
                                type-def type-opaque)))
                   #f)
                  (else (resolve-type-fully unwrapped type-env)))))))
        ;; Legacy: (ident "name")
        ((ident)
         (let ((info (env-lookup type-env (sexp-name (cadr expr)))))
           (if (not info) #f
               (let ((unwrapped (unwrap-type info)))
                 (cond
                  ;; const-def: infer type from the constant's expression
                  ((and (pair? unwrapped) (eq? (car unwrapped) 'const-def))
                   (static-type-of (caddr unwrapped) type-env))
                  ;; proc/task/func-def: not a value — #f
                  ((and (pair? unwrapped)
                        (memq (car unwrapped)
                              '(proc-def task-def func-def func-external
                                type-def type-opaque)))
                   #f)
                  ;; Concrete or named type — resolve it
                  (else (resolve-type-fully unwrapped type-env)))))))

        ;; --- Literals (legacy tags) ---
        ((int-lit hex-lit) '(integer #f #t () ()))
        ((bool-lit)        '(boolean #f))
        ((string-lit)      '(string #f))

        ;; --- Arithmetic / bitwise ---
        ;; FCSP §5.6: & | ^ on (bool, bool) → bool; on (int, int) → int.
        ;; ~ on bool → bool; on int → int.
        ;; New operators: + - * / % ** << >>
        ((+ * / % ** << >>
          add mul div mod exp lshift rshift)
         '(integer #f #t () ()))
        ;; - can be unary (neg) or binary (sub)
        ((-)
         (if (null? (cddr expr))
             '(integer #f #t () ())   ;; unary minus
             '(integer #f #t () ())))  ;; binary subtract
        ;; Legacy sub/neg
        ((sub neg) '(integer #f #t () ()))
        ;; & | ^ — bitwise on ints, logical on bools
        ((& | ^)
         (let ((lt (static-type-of (cadr expr) type-env))
               (rt (static-type-of (caddr expr) type-env)))
           (if (and (bool-type? lt) (bool-type? rt))
               '(boolean #f)
               '(integer #f #t () ()))))
        ;; Legacy bit-and/bit-or/bit-xor
        ((bit-and bit-or bit-xor)
         (let ((lt (static-type-of (cadr expr) type-env))
               (rt (static-type-of (caddr expr) type-env)))
           (if (and (bool-type? lt) (bool-type? rt))
               '(boolean #f)
               '(integer #f #t () ()))))
        ;; not — can be logical or bitwise depending on type
        ((not)
         (let ((ot (static-type-of (cadr expr) type-env)))
           (if (bool-type? ot)
               '(boolean #f)
               '(integer #f #t () ()))))
        ;; Legacy bit-not
        ((bit-not)
         (let ((ot (static-type-of (cadr expr) type-env)))
           (if (bool-type? ot)
               '(boolean #f)
               '(integer #f #t () ()))))
        ((pos)         (static-type-of (cadr expr) type-env))

        ;; --- Comparison / logical → bool ---
        ;; New operators: == != < > <= >=
        ((== != < > <= >=) '(boolean #f))
        ;; Legacy operators
        ((eq ne lt gt le ge) '(boolean #f))
        ((and or)            '(boolean #f))

        ;; --- Field/member access: base.field → field type from record ---
        ((member-access field-access)
         (let* ((base-expr (get-member-access-base expr))
                (fname-raw (get-member-access-field expr))
                (fkey (sexp-name fname-raw))
                (fname (sexp-name fname-raw))
                (base-type (static-type-of base-expr type-env)))
           (if (or (not base-type) (not fkey)) #f
               (let ((resolved (resolve-type-fully base-type type-env)))
                 (if (not (record-type? resolved)) #f
                     ;; Scan fields for the matching name
                     (let floop ((fs (record-fields resolved)))
                       (cond
                        ((null? fs) #f)
                        ((and (pair? (car fs))
                              (eq? (car (car fs)) 'field)
                              (eq? (sexp-name (field-name (car fs))) fkey))
                         (resolve-type-fully (field-type (car fs)) type-env))
                        (else (floop (cdr fs))))))))))

        ;; --- Enum value: (enum-val <enum-type> <integer>) → enum type ---
        ((enum-val)
         (cadr expr))

        ;; --- Array access: arr[idx] → element type ---
        ((array-access)
         (let ((arr-type (static-type-of (cadr expr) type-env)))
           (if (not arr-type) #f
               (let ((resolved (resolve-type-fully arr-type type-env)))
                 (cond
                  ((array-type? resolved)
                   (resolve-type-fully (array-elem-type resolved) type-env))
                  ((open-array-type? resolved)
                   (resolve-type-fully (open-array-elem-type resolved) type-env))
                  (else #f))))))

        ;; --- Array slice: a[lo..hi] → open-array-type of elem ---
        ((array-slice)
         (let ((arr-type (static-type-of (cadr expr) type-env)))
           (if (not arr-type) #f
               (let ((resolved (resolve-type-fully arr-type type-env)))
                 (cond
                  ((array-type? resolved)
                   `(open-array-type ,(resolve-type-fully
                                      (array-elem-type resolved) type-env)))
                  ((open-array-type? resolved)
                   resolved)   ;; slice of open array is still open array
                  (else #f))))))

        ;; --- number(expr) → nat-unbounded ---
        ((number) '(integer #f #f () ()))

        ;; --- Bit range/extraction: e{hi:lo} → bits[hi-lo+1] ---
        ;; New: (bits e hi lo), Legacy: (bit-range e hi lo)
        ((bits bit-range)
         (let ((hi-expr (caddr expr))
               (lo-expr (cadddr expr)))
           (let ((hi-val (cond ((number? hi-expr) hi-expr)
                               (else #f)))
                 (lo-val (cond ((number? lo-expr) lo-expr)
                               (else #f))))
             (if (and hi-val lo-val)
                 `(integer #f #f ,(+ (- hi-val lo-val) 1) ())
                 '(integer #f #t () ())))))

        ;; --- Function / procedure call → return type ---
        ;; New: (apply (id name) args ...), Legacy: (call "name" args ...)
        ((apply)
         (let* ((callee (cadr expr))
                (proc-key (cond
                           ((symbol? callee) callee)
                           ((string? callee) (string->symbol callee))
                           ((and (pair? callee) (memq (car callee) '(ident id)))
                            (cadr callee))
                           (else #f)))
                (proc-name proc-key)
                (info (if proc-key (env-lookup type-env proc-key) #f)))
           ;; Intrinsic return types: b2i → integer, i2b → bool
           (cond
            ((and proc-name (eq? proc-name 'b2i))
             '(integer #f #f 1 ()))
            ((and proc-name (eq? proc-name 'i2b))
             '(boolean #f))
            ((not info) #f)
            (else (let ((unwrapped (unwrap-type info)))
                 (cond
                  ((and (pair? unwrapped)
                        (memq (car unwrapped) '(proc-def task-def)))
                   (resolve-type-fully (cadddr unwrapped) type-env))
                  ((and (pair? unwrapped)
                        (memq (car unwrapped) '(func-def func-external)))
                   (resolve-type-fully (cadddr unwrapped) type-env))
                  (else #f)))))))
        ((call)
         (let* ((proc-name (cadr expr))
                (proc-key (sexp-name proc-name))
                (info (env-lookup type-env proc-key)))
           (if (not info) #f
               (let ((unwrapped (unwrap-type info)))
                 (cond
                  ;; (proc-def name formals ret-type body)
                  ((and (pair? unwrapped)
                        (memq (car unwrapped) '(proc-def task-def)))
                   (resolve-type-fully (cadddr unwrapped) type-env))
                  ;; (func-def name formals ret-type body)
                  ((and (pair? unwrapped)
                        (memq (car unwrapped) '(func-def func-external)))
                   (resolve-type-fully (cadddr unwrapped) type-env))
                  (else #f))))))

        ;; --- Qualified call: Mod.f(args) → return type of Mod.f ---
        ((call-qualified)
         (let* ((mod-name-q (cadr expr))
                (proc-name (caddr expr)))
           (check-qualified-import! type-env mod-name-q proc-name)
           (let ((info (env-lookup-qualified type-env mod-name-q proc-name)))
           (if (not info)
               (let ((ir (env-lookup-import type-env mod-name-q)))
                 (if (not ir)
                     (elab-error (string-append
                      "Semantic error: interface '"
                      (if (symbol? mod-name-q) (symbol->string mod-name-q)
                          (if (string? mod-name-q) mod-name-q "?"))
                      "' not imported. Cannot call '"
                      (if (symbol? mod-name-q) (symbol->string mod-name-q)
                          (if (string? mod-name-q) mod-name-q "?"))
                      "." (if (symbol? proc-name) (symbol->string proc-name)
                              (if (string? proc-name) proc-name "?"))
                      "'.")))
                 #f)
               (cond
                ((and (pair? info)
                      (memq (car info) '(func-def func-external)))
                 (resolve-type-fully (cadddr info) type-env))
                (else #f))))))

        ;; --- Type builtins ---
        ((unpack)
         ;; (unpack expr type) — result has the given type
         (if (> (length expr) 2)
             (resolve-type-fully (caddr expr) type-env)
             #f))
        ((pack)           '(integer #f #t () ()))
        ((first-of last-of)
         (resolve-type-fully (cadr expr) type-env))
        ((val decode rep)
         ;; (val expr type) / (decode expr type) / (rep expr type)
         (if (> (length expr) 2)
             (resolve-type-fully (caddr expr) type-env)
             #f))
        ((succ pred)      (static-type-of (cadr expr) type-env))
        ((ord)            '(integer #f #t () ()))
        ((abstract)
         (let ((t (static-type-of (cadr expr) type-env)))
           (if (and t (represents-type? t))
               (resolve-type-fully (cadr t) type-env)  ;; abs type
               #f)))
        ((bitsize bytesize) '(integer #f #f () ()))

        ;; --- Probe: bool ---
        ((probe)          '(boolean #f))

        ;; --- Set operations ---
        ((set-member)     '(boolean #f))
        ((set-literal)    #f)  ;; set type needs element type context

        ;; --- Conditional: type of first alternative (conservative) ---
        ((conditional)
         (if (> (length expr) 2)
             (static-type-of (caddr expr) type-env)
             #f))

        ;; --- Reduce operations → int ---
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         '(integer #f #t () ()))

        ;; --- Default: unknown ---
        (else #f))))))


;;; ================================================================
;;; Expression name checker: walk expr tree, report undeclared idents
;;; ================================================================

;; Check if a name exists in ANY imported interface in the env chain.
;; This catches constants like EXC_NONE from "import MipsTypes".
(define (env-find-in-any-import env name)
  (if (not env) #f
      (let loop ((imports (env-imports env)))
        (cond
         ((null? imports)
          (env-find-in-any-import (env-parent env) name))
         ((interface-record-lookup (cdar imports) name) #t)
         (else (loop (cdr imports)))))))

(define (check-expr-names! expr type-env mod-name)
  (cond
   ;; New AST: bare literals — no sub-expressions to check
   ((number? expr) #f)
   ((boolean? expr) #f)
   ((string? expr) #f)
   ((not (pair? expr)) #f)
   (else
    (let ((tag (car expr)))
      (case tag
        ;; New: (id name) with symbol name
        ((id)
         (let* ((raw-name (get-id-name expr))
                (key raw-name)
                (name raw-name))
           (if (not (or (env-lookup type-env key)
                        (env-find-in-any-import type-env name)))
               (elab-error (string-append
                "Semantic error: undeclared identifier '" name
                "' in expression in module " mod-name ".")))))
        ;; Legacy: (ident "name")
        ((ident)
         (let* ((raw (cadr expr))
                (key (sexp-name raw))
                (name raw))
           (if (not (or (env-lookup type-env key)
                        (env-find-in-any-import type-env name)))
               (elab-error (string-append
                "Semantic error: undeclared identifier '" name
                "' in expression in module " mod-name ".")))))
        ;; Binary operators: check both operands
        ;; New tags: + * / % ** << >> & | ^ == != < > <= >=
        ;; Legacy tags: add sub mul div mod exp bit-and bit-or bit-xor
        ;;              lshift rshift eq ne lt gt le ge
        ((+ * / % ** << >> & | ^
          add mul div mod exp
          bit-and bit-or bit-xor lshift rshift
          == != < > <= >=
          eq ne lt gt le ge and or xor)
         (check-expr-names! (cadr expr) type-env mod-name)
         (if (pair? (cddr expr))
             (check-expr-names! (caddr expr) type-env mod-name))
         ;; Type checks for comparison operators
         (if (memq tag '(eq ne lt gt le ge == != < > <= >=))
             (if (pair? (cddr expr))
                 (let* ((lt-raw (static-type-of (cadr expr) type-env))
                        (rt-raw (static-type-of (caddr expr) type-env))
                        (lt-type (if lt-raw (resolve-type-fully lt-raw type-env) #f))
                        (rt-type (if rt-raw (resolve-type-fully rt-raw type-env) #f)))
                   (if (and lt-type rt-type (pair? lt-type) (pair? rt-type))
                       (cond
                        ;; Enum vs enum (different types)
                        ((and (enum-type? lt-type) (enum-type? rt-type)
                              (not (type-equal? lt-type rt-type)))
                         (elab-error (string-append
                          "Type error: cannot compare "
                          (type->string lt-type) " with "
                          (type->string rt-type)
                          ". Distinct enumeration types are not interchangeable.")))
                        ;; Enum vs integer
                        ((and (enum-type? lt-type) (integer-type? rt-type))
                         (elab-error (string-append
                          "Type error: cannot compare enum "
                          (type->string lt-type)
                          " with integer in module " mod-name
                          ". Use ord() to convert enum to integer.")))
                        ((and (integer-type? lt-type) (enum-type? rt-type))
                         (elab-error (string-append
                          "Type error: cannot compare integer with enum "
                          (type->string rt-type)
                          " in module " mod-name
                          ". Use ord() to convert enum to integer.")))
                        ;; Bool vs integer
                        ((and (bool-type? lt-type) (integer-type? rt-type))
                         (elab-error (string-append
                          "Type error: cannot compare bool with integer"
                          " in module " mod-name
                          ". Use b2i()/i2b() for conversion.")))
                        ((and (integer-type? lt-type) (bool-type? rt-type))
                         (elab-error (string-append
                          "Type error: cannot compare integer with bool"
                          " in module " mod-name
                          ". Use b2i()/i2b() for conversion.")))
                        (else #f)))))))
        ;; - can be unary or binary
        ((-)
         (check-expr-names! (cadr expr) type-env mod-name)
         (if (pair? (cddr expr))
             (check-expr-names! (caddr expr) type-env mod-name)))
        ;; Legacy sub
        ((sub)
         (check-expr-names! (cadr expr) type-env mod-name)
         (check-expr-names! (caddr expr) type-env mod-name))
        ;; Unary operators: check operand
        ;; not — both logical and bitwise NOT in new format
        ((not neg pos bit-not succ pred ord pack abstract probe)
         (check-expr-names! (cadr expr) type-env mod-name))
        ;; Field/member access: check base (field name is a string/symbol, not an expr)
        ((member-access field-access)
         (check-expr-names! (cadr expr) type-env mod-name))
        ;; Array access: check both base and index
        ((array-access)
         (check-expr-names! (cadr expr) type-env mod-name)
         (check-expr-names! (caddr expr) type-env mod-name)
         ;; Check: enum as array index requires ord()
         (let ((idx-type-raw (static-type-of (caddr expr) type-env)))
           (if idx-type-raw
               (let ((idx-type (resolve-type-fully idx-type-raw type-env)))
                 (if (enum-type? idx-type)
                     (elab-error (string-append
                      "Type error: enum value used as array index in module "
                      mod-name ". Use ord() to convert to integer.")))))))
        ;; Array slice: check base, lo, hi
        ((array-slice)
         (check-expr-names! (cadr expr) type-env mod-name)
         (check-expr-names! (caddr expr) type-env mod-name)
         (check-expr-names! (cadddr expr) type-env mod-name))
        ;; number(): check argument
        ((number)
         (check-expr-names! (cadr expr) type-env mod-name))
        ;; Bit range/extraction: check value, hi, lo + type + OOB check
        ;; New: (bits e hi lo), Legacy: (bit-range e hi lo)
        ((bits bit-range)
         (check-expr-names! (cadr expr) type-env mod-name)
         (check-expr-names! (caddr expr) type-env mod-name)
         (check-expr-names! (cadddr expr) type-env mod-name)
         ;; Type check: base must be an integer type (not bool, enum, record)
         (let ((base-type-raw (static-type-of (cadr expr) type-env)))
           (if base-type-raw
               (let ((base-type (resolve-type-fully base-type-raw type-env)))
                 (cond
                  ((bool-type? base-type)
                   (elab-error (string-append
                    "Type error: bit-range on boolean value in module "
                    mod-name ". Bit extraction requires an integer type.")))
                  ((enum-type? base-type)
                   (elab-error (string-append
                    "Type error: bit-range on enum value in module "
                    mod-name ". Use ord() to convert to integer first.")))
                  ((record-type? base-type)
                   (elab-error (string-append
                    "Type error: bit-range on record value in module "
                    mod-name ". Bit extraction requires an integer type.")))))))
         ;; OOB check: if base has bits type, verify hi < width
         (let* ((base (cadr expr))
                (hi-expr (caddr expr))
                (bkey (expr->simple-symbol base))
                (btype-raw (if bkey (env-lookup type-env bkey) #f))
                (btype (if btype-raw (resolve-type-fully
                                      (unwrap-type btype-raw) type-env) #f))
                (hi-val (cond ((number? hi-expr) hi-expr)
                              (else #f)))
                (width (cond
                        ;; New format: (integer branded? signed? W ())
                        ((and btype (pair? btype) (eq? (car btype) 'integer)
                              (number? (integer-width btype)))
                         (integer-width btype))
                        ;; Legacy: (bits-type N) where N is number
                        ;; (bits-type (int-lit N)) form removed
                        ;; Legacy: (bits-type N)
                        ((and btype (pair? btype)
                              (eq? (car btype) 'bits-type)
                              (number? (cadr btype)))
                         (cadr btype))
                        (else #f))))
           (if (and hi-val width (number? hi-val) (number? width)
                    (>= hi-val width))
               (let ((lo-expr (cadddr expr)))
                 (elab-error (string-append
                  "Semantic error: bit-range {" (number->string hi-val)
                  ":" (number->string
                       (cond ((number? lo-expr) lo-expr)
                             (else 0)))
                  "} exceeds width of bits[" (number->string width)
                  "] (max index is " (number->string (- width 1)) ")."))))))
        ;; Call: check arguments (proc name is a string)
        ((call)
         (for-each (lambda (a) (check-expr-names! a type-env mod-name))
                   (cddr expr)))
        ;; Apply: check arguments (callee is (id name) or string)
        ((apply)
         (let* ((callee (cadr expr))
                (pn (cond ((symbol? callee) callee)
                          ((string? callee) (string->symbol callee))
                          ((and (pair? callee) (memq (car callee) '(ident id)))
                           (cadr callee))
                          (else #f))))
           (if pn (tc-intrinsic-args! pn (cddr expr) type-env mod-name))
           (for-each (lambda (a) (check-expr-names! a type-env mod-name))
                     (cddr expr))))
        ;; Qualified call: check module is imported + check arguments
        ((call-qualified)
         (let ((mod-q (cadr expr)))
           (if (not (env-unit-has-import? type-env mod-q))
               (elab-error (string-append
                "Semantic error: interface '"
                (if (symbol? mod-q) (symbol->string mod-q)
                    (if (string? mod-q) mod-q "?"))
                "' not imported in module " mod-name "."))))
         (for-each (lambda (a) (check-expr-names! a type-env mod-name))
                   (cdddr expr)))
        ;; val/unpack/decode/rep: first arg is expr, rest are types
        ((val unpack decode rep)
         (check-expr-names! (cadr expr) type-env mod-name))
        ;; Conditional: check condition and both alternatives
        ((conditional)
         (check-expr-names! (cadr expr) type-env mod-name)
         (if (> (length expr) 2)
             (check-expr-names! (caddr expr) type-env mod-name))
         (if (> (length expr) 3)
             (check-expr-names! (cadddr expr) type-env mod-name)))
        ;; Reduce: bind loop var, check body
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         (if (> (length expr) 3)
             (let ((reduce-env (make-env type-env)))
               (env-bind! reduce-env (cadr expr) '(integer #f #f () ()))
               (check-expr-names! (cadddr expr) reduce-env mod-name))))
        ;; set-member: check value expr + element type vs set base type
        ((set-member)
         (check-expr-names! (cadr expr) type-env mod-name)
         ;; (set-member elem-expr set-expr)
         ;; Check element type matches set's base type
         (if (> (length expr) 2)
             (let ((elem-type-raw (static-type-of (cadr expr) type-env))
                   (set-type-raw  (static-type-of (caddr expr) type-env)))
               (if (and elem-type-raw set-type-raw)
                   (let ((elem-type (resolve-type-fully elem-type-raw type-env))
                         (set-type  (resolve-type-fully set-type-raw type-env)))
                     (if (and (set-type? set-type) (pair? set-type))
                         (let ((base-type (resolve-type-fully
                                           (set-base-type set-type) type-env)))
                           (if (and (pair? elem-type) (pair? base-type)
                                    (not (type-equal? elem-type base-type)))
                               (elab-error (string-append
                                "Type error: element type "
                                (type->string elem-type)
                                " does not match set base type "
                                (type->string base-type)
                                " in module " mod-name "."))))))))))
        ;; nondet: underscore (_) is only legal in send/assign/receive
        ;; contexts.  If we reach here, it means (nondet) appeared inside
        ;; a subexpression (binary op, unary op, call arg, etc.) — reject.
        ((nondet)
         (elab-error (string-append
          "Semantic error: '_' (nondeterministic value) is not allowed "
          "in subexpressions in module " mod-name
          ". '_' may only appear as: R!_, x := _, or L?_.")))
        ;; Literals (legacy tags), types, unknowns — no sub-expressions to check
        ((int-lit hex-lit bool-lit string-lit) #f)
        (else #f))))))


;; Check that a send's value type matches the channel/port type.
;; Uses assignment-compat for the new checked/truncating semantics.
;; val-expr is the actual expression node (for constant-literal range checks).
(define (check-send-type! chan-name chan-type val-name val-type mod-name
                          . opt-val-expr)
  (if (not (and (pair? chan-type) (pair? val-type)))
      #f
      (let* ((ct chan-type)
             (vt val-type)
             (val-expr (if (pair? opt-val-expr) (car opt-val-expr) #f))
             (compat (cond
                      ((equal? ct vt) 'ok)
                      ((and (concrete-type? ct) (concrete-type? vt))
                       (assignment-compat ct vt))
                      (else 'ok))))
        (case compat
          ((ok coerce) #f)
          ((checked)
           ;; For sends: checked means runtime check needed.
           ;; FCSP §5.6: integer literals are valid on any integer port if
           ;; the value fits.  Check constant literals before erroring.
           (if (and (concrete-type? ct) (concrete-type? vt)
                    (not (subtype? vt ct)))
               ;; Before erroring: if the value is a constant that fits
               ;; in the target range, accept it silently.
               (let ((const-val (cond
                                 ((and val-expr (number? val-expr)) val-expr)
                                 ((and val-expr (pair? val-expr)
                                       (memq (car val-expr) '(int-lit hex-lit)))
                                  (cadr val-expr))
                                 (else #f))))
                 (if const-val
                     ;; Constant literal: check if it fits in the target range
                     (let ((lo (nat-type-lo ct))
                           (hi (nat-type-hi ct)))
                       (if (not (and lo hi (<= lo const-val) (<= const-val hi)))
                           (elab-error (string-append
                            "Type error: constant " (number->string const-val)
                            " does not fit in port '" chan-name "' range "
                            (type->string ct) "."))))
                     ;; Non-constant: runtime check needed.
                     (elab-warning (string-append
                      "Send on port '" chan-name "': value type "
                      (type->string vt) " may not fit in "
                      (type->string ct) " (runtime check)."))))))
          ((truncating)
           ;; bits/sbits truncation is defined behavior per manual §4.3:
           ;; "Assignment to a bits variable truncates the value to W bits.
           ;;  No runtime error."  Send has assignment semantics (§12.1).
           #f)
          ((error)
           (elab-error (string-append
            "Send type mismatch: value type " (type->string vt)
            " on port type " (type->string ct)
            " in module " mod-name ".")))))))
;; Check range for var-decl-init
(define (check-range-init! var-name var-type init-val mod-name)
  (let ((has-range (cond
                    ;; New format: (integer branded? signed? width (lo hi))
                    ((and (pair? var-type) (eq? (car var-type) 'integer)
                          (pair? (car (cddddr var-type))))
                     #t)
                    ;; Legacy: (nat-type lo hi) or (int-type lo hi)
                    ((and (pair? var-type)
                          (memq (car var-type) '(nat-type int-type)))
                     #t)
                    (else #f))))
    (if has-range
        (let* ((lo (cond
                    ((eq? (car var-type) 'integer) (car (car (cddddr var-type))))
                    (else (cadr var-type))))
               (hi (cond
                    ((eq? (car var-type) 'integer) (cadr (car (cddddr var-type))))
                    (else (caddr var-type))))
               ;; Try to constant-fold the init value
               (v (cond
                   ((number? init-val) init-val)
                   ;; Try eval-const for expressions like (+ 200 100)
                   ((pair? init-val)
                    (let ((folded (eval-const init-val (make-env #f))))
                      (if (number? folded) folded #f)))
                   (else #f))))
          (if (and (number? lo) (number? hi) (number? v))
              (if (or (< v lo) (> v hi))
                  (elab-error (string-append
                   "Range error: initial value " (number->string v)
                   " is outside the range ["
                   (number->string lo) ".." (number->string hi)
                   "] for type " (type->string var-type) "."))))))))

;; Check guard expression for type errors (enum/type mismatches)
(define (check-guard-expr! expr type-env mod-name)
  ;; Check undeclared identifiers in the guard expression
  (check-expr-names! expr type-env mod-name)
  ;; Type-specific checks
  (if (not (pair? expr)) #f
      (let ((tag (car expr)))
        (case tag
          ;; eq/neq/lt/gt/le/ge: check operand compatibility
          ;; Use static-type-of for all expressions, not just simple names
          ;; New: == != < > <= >=, Legacy: eq ne lt gt le ge
          ((== != < > <= >= eq ne lt gt le ge)
           (let* ((lhs (cadr expr))
                  (rhs (caddr expr))
                  (lt-type-raw (static-type-of lhs type-env))
                  (rt-type-raw (static-type-of rhs type-env))
                  (lt-type (if lt-type-raw
                               (resolve-type-fully lt-type-raw type-env) #f))
                  (rt-type (if rt-type-raw
                               (resolve-type-fully rt-type-raw type-env) #f)))
             (if (and lt-type rt-type (pair? lt-type) (pair? rt-type))
                 (cond
                  ;; Enum cross-type comparison
                  ((and (enum-type? lt-type) (enum-type? rt-type)
                        (not (type-equal? lt-type rt-type)))
                   (elab-error (string-append
                    "Type error: cannot compare "
                    (type->string lt-type) " with "
                    (type->string rt-type)
                    " in guard. Distinct enumeration types.")))
                  ;; Enum vs integer
                  ((or (and (enum-type? lt-type) (integer-type? rt-type))
                       (and (integer-type? lt-type) (enum-type? rt-type)))
                   (elab-error (string-append
                    "Type error: cannot compare enum with integer"
                    " in guard. Use ord() to convert.")))
                  ;; Bool vs integer
                  ((or (and (bool-type? lt-type) (integer-type? rt-type))
                       (and (integer-type? lt-type) (bool-type? rt-type)))
                   (elab-error (string-append
                    "Type error: cannot compare bool with integer"
                    " in guard. Use b2i()/i2b() for conversion.")))
                  (else #f)))))
          ;; Boolean connectives: recurse (type-specific checks only,
          ;; name checking already done above via check-expr-names!)
          ((&& || and or) (check-guard-expr! (cadr expr) type-env mod-name)
                    (check-guard-expr! (caddr expr) type-env mod-name))
          ((not)    (check-guard-expr! (cadr expr) type-env mod-name))
          (else #f)))))

;; Type-check subcells: verify channel types match + direction conflicts
;;
;; type-check-subcells!: thin dispatcher calling per-item helpers.
;; Three passes: register channels, check instances, check directions.
;;
(define (type-check-subcells! items type-env mod-name global-env)
  ;; Pass 1: register channel types
  (for-each
   (lambda (item)
     (cond
      ((and (pair? item) (eq? (car item) 'chan-decl))
       (tc-chan-decl! item type-env))
      ;; instance with channel-type: var c := new(channel(bits[8]))
      ((and (pair? item) (memq (car item) '(instance new-instance))
            (pair? (caddr item))
            (eq? (car (caddr item)) 'channel-type))
       (tc-chan-decl! (list 'chan-decl (cadr item) (caddr item)) type-env))))
   items)
  ;; Pass 2: check instances + collect direction usage
  ;; dirs-pair is (chan-dirs . shared-dirs)
  ;; Also handle chan-decl with instantiated-type (parser's instance syntax):
  ;;   (chan-decl "a" (instantiated-type (field-access (ident "Src") "T") (actuals (ident "c"))))
  (let ((dirs-pair (cons '() '())))
    (for-each
     (lambda (item)
       (cond
        ((and (pair? item) (memq (car item) '(instance new-instance)))
         (set! dirs-pair
               (tc-instance! item type-env mod-name global-env dirs-pair)))
        ;; chan-decl with instantiated-type = instance declaration
        ((and (pair? item) (eq? (car item) 'chan-decl)
              (pair? (caddr item))
              (eq? (car (caddr item)) 'instantiated-type))
         (let* ((inst-name (cadr item))
                (inst-type-expr (caddr item))
                ;; Extract the process type from (instantiated-type base (actuals ...))
                (base (cadr inst-type-expr))
                (actuals-clause (caddr inst-type-expr))
                (bindings (cdr actuals-clause))
                ;; Convert to instance format for tc-instance!
                (inst-item `(instance ,inst-name ,base (bindings ,@bindings))))
           (set! dirs-pair
                 (tc-instance! inst-item type-env mod-name global-env dirs-pair))))))
     items)
    ;; Pass 3: check channel direction conflicts
    (tc-check-chan-dirs! (car dirs-pair))
    ;; Pass 4: check shared variable direction constraints
    (tc-check-shared-dirs! (cdr dirs-pair))))

;; --- Pass 1 helper: register a channel declaration ---
(define (tc-chan-decl! item type-env)
  (let ((chan-key (sexp-name (cadr item)))
        (chan-type (caddr item)))
    (cond
     ;; Typed channel: (channel-type data-type)
     ((and (pair? chan-type) (eq? (car chan-type) 'channel-type)
           (not (null? (cdr chan-type))))
      (let ((data-ty (cadr chan-type)))
        ;; Reject unbounded types — channels are wires, wires have fixed widths
        (if (and (pair? data-ty)
                 (memq (car data-ty) '(nat-unbounded int-unbounded)))
            (elab-error (string-append
              "Semantic error: channel '"
              chan-key
              "' has unbounded type. Channels must have fixed width.")))
        ;; Reject unbounded unified integer format: (integer _ _ () ())
        (if (and (pair? data-ty)
                 (eq? (car data-ty) 'integer)
                 (>= (length data-ty) 4)
                 (null? (cadddr data-ty)))
            (elab-error (string-append
              "Semantic error: channel '"
              chan-key
              "' has unbounded type. Channels must have fixed width.")))
        (env-bind! type-env chan-key data-ty)))
     ;; Untyped channel: (channel-type) — mark as untyped, infer later
     ((and (pair? chan-type) (eq? (car chan-type) 'channel-type)
           (null? (cdr chan-type)))
      (env-bind! type-env chan-key '(untyped-channel)))
     ;; Other type expression (direct type, not wrapped in channel-type)
     (else
      (env-bind! type-env chan-key chan-type)))))

;; --- Pass 2 helper: check one instance's port bindings ---
;; Returns (chan-dirs . shared-dirs) pair.
(define (tc-instance! item type-env mod-name global-env dirs-pair)
  (let* ((inst-name (sexp-name (cadr item)))
         (raw-type (caddr item))
         ;; Unwrap instantiated-type: extract inner type and actuals
         (proc-type (if (and (pair? raw-type)
                             (eq? (car raw-type) 'instantiated-type))
                        (cadr raw-type) raw-type))
         (rest (cdddr item))
         (bindings-clause
          (cond
           ;; Bindings from instantiated-type actuals
           ((and (pair? raw-type)
                 (eq? (car raw-type) 'instantiated-type)
                 (pair? (cddr raw-type))
                 (pair? (caddr raw-type))
                 (eq? (car (caddr raw-type)) 'actuals))
            (cons 'bindings (cdr (caddr raw-type))))
           ((and (pair? rest) (pair? (car rest))
                 (eq? (car (car rest)) 'bindings))
            (car rest))
           ((and (pair? rest) (pair? (cdr rest))
                 (pair? (cadr rest))
                 (eq? (car (cadr rest)) 'bindings))
            (cadr rest))
           (else '(bindings))))
         (ports (resolve-instance-ports proc-type global-env))
         (chan-dirs (car dirs-pair))
         (shared-dirs (cdr dirs-pair)))
    (if (and ports (pair? bindings-clause)
             (eq? (car bindings-clause) 'bindings))
        (begin
          (check-port-bindings! inst-name ports
            (cdr bindings-clause) type-env mod-name)
          ;; Track direction usage per channel and per shared variable
          (let loop ((ps ports) (bs (cdr bindings-clause))
                     (cdirs chan-dirs) (sdirs shared-dirs))
            (if (and (pair? ps) (pair? bs))
                (let* ((port (car ps))
                       (binding (car bs))
                       (port-tag (if (pair? port) (car port) #f))
                       (port-dir (if (and (pair? port)
                                          (memq port-tag '(port strap-port)))
                                     (caddr port) #f))
                       (bind-name (expr->simple-name binding))
                       (is-shared (eq? port-tag 'strap-port)))
                  (if (and bind-name port-dir)
                      (let* ((target-dirs (if is-shared sdirs cdirs))
                             (existing (assoc bind-name target-dirs)))
                        (if existing
                            (begin
                              (set-cdr! existing
                                        (cons (list port-dir inst-name)
                                              (cdr existing)))
                              (loop (cdr ps) (cdr bs) cdirs sdirs))
                            (let ((new-entry (cons bind-name
                                                   (list (list port-dir inst-name)))))
                              (if is-shared
                                  (loop (cdr ps) (cdr bs) cdirs (cons new-entry sdirs))
                                  (loop (cdr ps) (cdr bs) (cons new-entry cdirs) sdirs)))))
                      (loop (cdr ps) (cdr bs) cdirs sdirs)))
                (cons cdirs sdirs))))
        dirs-pair)))

;; --- Pass 3 helper: check for direction conflicts ---
(define (tc-check-chan-dirs! chan-dirs)
  (for-each
   (lambda (entry)
     (let* ((chan-name (car entry))
            (usages (cdr entry))
            (outputs (filter (lambda (u) (or (eq? (car u) '+) (eq? (car u) '+-))) usages))
            (inputs  (filter (lambda (u) (or (eq? (car u) '-) (eq? (car u) '+-))) usages)))
       (if (> (length outputs) 1)
           (elab-error (string-append
            "Direction error: channel '" chan-name
            "' has multiple senders: " (cadr (car outputs))
            " and " (cadr (cadr outputs))
            ". A channel must have exactly one sender.")))
       (if (> (length inputs) 1)
           (elab-error (string-append
            "Direction error: channel '" chan-name
            "' has multiple receivers: " (cadr (car inputs))
            " and " (cadr (cadr inputs))
            ". A channel must have exactly one receiver.")))))
   chan-dirs))

;; --- Pass 4 helper: check shared variable direction constraints ---
;; Per manual: must have at least one writer, at least one reader.
;; Multiple writers are legal but noted (proof obligation).
(define (tc-check-shared-dirs! shared-dirs)
  (for-each
   (lambda (entry)
     (let* ((var-name (car entry))
            (usages (cdr entry))
            (writers (filter (lambda (u) (or (eq? (car u) '+) (eq? (car u) '+-))) usages))
            (readers (filter (lambda (u) (or (eq? (car u) '-) (eq? (car u) '+-))) usages)))
       (if (null? writers)
           (elab-error (string-append
            "Shared variable error: '" var-name
            "' has no writer. A shared variable must have "
            "at least one writer (+ or +-) connection.")))
       (if (null? readers)
           (elab-error (string-append
            "Shared variable error: '" var-name
            "' has no reader. A shared variable must have "
            "at least one reader (- or +-) connection.")))
       (if (> (length writers) 1)
           (elab-warning (string-append
            "Shared variable note: '" var-name
            "' has multiple writers (" (number->string (length writers))
            "). This creates a proof obligation for race freedom.")))))
   shared-dirs))

;; Extract a simple name from an expression (id or ident)
(define (expr->simple-name expr)
  (cond
   ((and (pair? expr) (memq (car expr) '(ident id)))
    (sexp-name (cadr expr)))
   (else #f)))

;; Like expr->simple-name but returns a symbol for env lookups (#118).
(define (expr->simple-symbol expr)
  (cond
   ((and (pair? expr) (memq (car expr) '(ident id)))
    (cadr expr))
   (else #f)))


;; ===================================================================
;; Helpers
;; ===================================================================

;; Build an interface-record from an interface sexp, resolving types
(define (build-interface-record intf-sexp env)
  (let* ((name (sexp-name (cadr intf-sexp)))
         (body (cddr intf-sexp))
         (intf-env (make-env env))
         (bindings '()))

    ;; Pre-pass: register func/proc/external declarations so
    ;; const-def purity checks can find them
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((proc-def proc-forward proc-external func-def func-forward func-external
               task-def task-forward task-external)
              (let ((ikey (sexp-name (cadr item))))
                (env-bind! intf-env ikey item)
                ;; Mark impure if has channel ops
                (if (and (memq (car item) '(proc-def func-def))
                         (proc-has-channel-op? item))
                    (env-bind! intf-env
                      (string->symbol (string-append "__impure__" ikey)) #t))))
             (else #f))))
     body)

    ;; First pass: register consts so later decls can reference them
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((const-def)
              (let ((ckey (sexp-name (cadr item)))
                    (cname (sexp-name (cadr item))))
              ;; Check for duplicate const name
              (if (env-lookup-local intf-env ckey)
                  (elab-error (string-append
                   "Semantic error: duplicate constant '" cname
                   "' in interface '" name "'.")))
              ;; Check const purity
              (check-const-purity! cname (caddr item) intf-env)
              (let ((val (eval-const (caddr item) intf-env)))
                (env-bind! intf-env ckey `(const-def ,cname ,val))
                (set! bindings
                      (cons (cons cname `(const-def ,cname ,val))
                            bindings)))))
             ((import)
              (let ((iname (qname-base-name (cadr item))))
                (resolve-import-name! iname env)
                (let ((ir (env-lookup env (string->symbol iname))))
                  (if ir (env-import! intf-env ir)
                      (elab-error (string-append
                       "Import error: interface '" iname
                       "' not found (imported in '" name "')."))))))
             ((import-as)
              (let ((iname (qname-base-name (cadr item))))
                (resolve-import-name! iname env)
                (let ((ir (env-lookup env (string->symbol iname))))
                  (if ir (env-import! intf-env ir (caddr item))
                      (elab-error (string-append
                       "Import error: interface '" iname
                       "' not found (imported in '" name "')."))))))
             ((from-import)
              ;; Multi-name from-import in interfaces
              (let* ((iname (qname-base-name (cadr item)))
                     (names (cddr item)))
                (resolve-import-name! iname env)
                (let ((ir (or (env-lookup env (string->symbol iname))
                              (env-lookup-import env iname))))
                  (if ir (process-from-import-names! intf-env ir names)
                      (elab-error (string-append
                       "Import error: interface '" iname
                       "' not found (imported in '" name "')."))))))
             ((from-import-as)
              (let ((iname (qname-base-name (cadr item))))
                (resolve-import-name! iname env)
                (let ((ir (or (env-lookup env (string->symbol iname))
                              (env-lookup-import env iname))))
                  (if ir (env-from-import! intf-env ir
                                           (caddr item) (cadddr item))))))
             (else #f))))
     body)

    ;; Second pass: type-defs and other decls
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((type-def)
              (let* ((tkey (sexp-name (cadr item)))
                     (tname tkey)
                     (resolved `(type-def ,tname
                                        ,(resolve-type (caddr item) intf-env))))
                ;; Check for duplicate identifier
                (if (env-lookup-local intf-env tkey)
                    (elab-error (string-append
                     "Semantic error: identifier '" tname
                     "' already declared in interface '" name "'.")))
                (env-bind! intf-env tkey resolved)
                (set! bindings (cons (cons tname resolved) bindings))
                ;; If this is a represents-type, register enum values as constants
                ;; and check for non-injective encoding (duplicate values)
                (let ((ty (caddr item)))
                  (if (and (pair? ty) (eq? (car ty) 'represents-type))
                      (let ((encodings (cddr ty)))
                        (for-each
                         (lambda (enc)
                           (if (and (pair? enc) (eq? (car enc) 'encoding-explicit))
                               (begin
                                 ;; Check injectivity: no two names map to same value
                                 (let chk ((pairs (cdr enc)) (seen '()))
                                   (if (pair? pairs)
                                       (let* ((p (car pairs))
                                              (ename (encoding-pair-member-name (car p)))
                                              (ename-str (symbol->string ename))
                                              (eval (cadr p))
                                              (dup (assoc eval seen)))
                                         (if dup
                                             (elab-error (string-append
                                              "Semantic error: explicit encoding for type '"
                                              tname
                                              "' is not injective — values '"
                                              (cdr dup) "' and '" ename-str
                                              "' both map to "
                                              (number->string eval) ".")))
                                         (chk (cdr pairs)
                                              (cons (cons eval ename-str) seen)))))
                                 ;; Register values as constants
                                 (for-each
                                  (lambda (pair)
                                    (if (pair? pair)
                                        (let ((ename (encoding-pair-member-name (car pair)))
                                              (eval  (cadr pair)))
                                          (env-bind! intf-env ename
                                                     `(const-def ,ename ,eval))
                                          (set! bindings
                                                (cons (cons ename `(const-def ,ename ,eval))
                                                      bindings)))))
                                  (cdr enc)))))
                         encodings))))))
             ((type-opaque)
              (let* ((tkey (sexp-name (cadr item)))
                     (tname tkey)
                     (resolved `(type-opaque ,tname
                                           ,(resolve-type (caddr item) intf-env))))
                (env-bind! intf-env tkey resolved)
                (set! bindings (cons (cons tname resolved) bindings))))
             ((proc-def proc-forward proc-external)
              (let ((pkey (sexp-name (cadr item)))
                    (pname (sexp-name (cadr item))))
                (set! bindings (cons (cons pname item) bindings))
                (env-bind! intf-env pkey item)
                ;; Check non_pure_const: if proc-def has send/recv, mark impure
                (if (and (eq? (car item) 'proc-def)
                         (proc-has-channel-op? item))
                    (env-bind! intf-env
                      (string->symbol (string-append "__impure__" pname)) #t))))
             ((assume guarantee invariant)
              ;; Contract: (assume name expr) or (assume name (string-lit "..."))
              ;; String form is legacy documentation.
              ;; Expression form is a boolean expression over ghost vars
              ;; (for the proof system, not runtime checking).
              ;; Resolve the expression so constants fold.
              (let* ((name (sexp-name (cadr item)))
                     (body (caddr item))
                     (is-string (or (string? body)
                                    (and (pair? body)
                                         (eq? (car body) 'string-lit))))
                     (resolved
                      (if is-string
                          ;; String: store as-is
                          item
                          ;; Expression: resolve (but don't fold — ghost refs
                          ;; won't resolve to concrete values at elaboration time)
                          `(,(car item) ,name ,(resolve-expr body intf-env)))))
                (set! bindings (cons (cons name resolved) bindings))))
             ((ghost-var)
              (set! bindings (cons (cons (sexp-name (cadr item)) item) bindings)))
             ;; Abstraction forward declarations (interface level)
             ;; Names may be "string" or (qualified "I" "T")
             ((abstraction-forward)
              (let* ((concrete-name (cadr item))
                     (abstract-name (caddr item))
                     (concrete-str
                       (if (string? concrete-name) concrete-name
                           (string-append (cadr concrete-name) "."
                                          (caddr concrete-name))))
                     (abstract-str
                       (if (string? abstract-name) abstract-name
                           (string-append (cadr abstract-name) "."
                                          (caddr abstract-name))))
                     (key (string-append "__abstraction__"
                                         concrete-str "->" abstract-str)))
                (set! bindings (cons (cons key item) bindings))
                (env-bind! intf-env (string->symbol key) item)))
             ;; func-def / func-forward / func-external from parser
             ((func-def func-forward func-external)
              (let ((fkey (sexp-name (cadr item)))
                    (fname (sexp-name (cadr item))))
              ;; Check: defaults only on input (-) formals
              (let ((fmls (caddr item)))
                (if (and (pair? fmls) (eq? (car fmls) 'formals))
                    (for-each
                     (lambda (f)
                       (if (and (pair? f) (eq? (car f) 'formal)
                                (> (length f) 4)
                                (not (eq? (caddr f) '-)))
                           (elab-error (string-append
                            "Semantic error: default parameter values are only "
                            "allowed on input (-) formals, not on '"
                            (sexp-name (cadr f)) "' (direction "
                            (caddr f) ")."))))
                     (cdr fmls))))
              (set! bindings (cons (cons fname item) bindings))
              (env-bind! intf-env fkey item)
              ;; Check non_pure_const: if func-def has send/recv, mark impure
              (if (and (eq? (car item) 'func-def)
                       (proc-has-channel-op? item))
                  (env-bind! intf-env
                    (string->symbol (string-append "__impure__" fname)) #t))))
             ;; task-def / task-forward / task-external from parser
             ((task-def task-forward task-external)
              (let ((tkey (sexp-name (cadr item)))
                    (tname tkey))
                (set! bindings (cons (cons tname item) bindings))
                (env-bind! intf-env tkey item)))
             ;; reveal-partial: subtype claim in interfaces
             ;; (reveal-partial "T" super-type-expr)
             ((reveal-partial)
              (let* ((type-name (sexp-name (cadr item)))
                     (super-type-raw (caddr item))
                     (super-type (resolve-type super-type-raw intf-env))
                     (port-map (if (> (length item) 3) (cadddr item) '()))
                     (key (string-append "__subtype__" type-name)))
                (env-bind! intf-env (string->symbol key)
                           `(subtype-claim ,type-name ,super-type ,port-map))
                (set! bindings (cons (cons key
                                     `(subtype-claim ,type-name ,super-type ,port-map))
                                    bindings))))
             ;; consts already handled in first pass
             ((const-def) #f)
             (else #f))))
     body)

    (make-interface-record name (reverse bindings))))


;; Resolve body items in a generic instantiation
(define (resolve-generic-body body env)
  (map (lambda (item)
         (if (not (pair? item)) item
             (case (car item)
               ((const-def)
                (let* ((ckey (sexp-name (cadr item)))
                       (cname ckey)
                       (val (eval-const (caddr item) env)))
                  (env-bind! env ckey `(const-def ,cname ,val))
                  `(const-def ,cname ,val)))
               ((type-def)
                (let* ((tkey (sexp-name (cadr item)))
                       (tname tkey)
                       (resolved `(type-def ,tname
                                          ,(resolve-type (caddr item) env))))
                  (env-bind! env tkey resolved)
                  resolved))
               ((type-opaque)
                `(type-opaque ,(sexp-name (cadr item))
                              ,(resolve-type (caddr item) env)))
               ((import import-as from-import from-import-as) item)
               ((proc-def)
                ;; Resolve types and expressions in the procedure body
                ;; so generic parameters are substituted
                (let* ((nkey (sexp-name (cadr item)))
                       (name nkey)
                       (formals (caddr item))
                       (ret-type (cadddr item))
                       (body (if (> (length item) 4) (car (cddddr item)) #f))
                       (resolved-formals
                        (map (lambda (f)
                               (if (and (pair? f) (>= (length f) 3))
                                   (list (car f) (cadr f)
                                         (resolve-type (caddr f) env))
                                   f))
                             (if (and (pair? formals) (eq? (car formals) 'formals))
                                 (cdr formals) formals)))
                       (resolved-ret (resolve-type ret-type env))
                       (resolved-body (if body (resolve-expr body env) body))
                       (resolved `(proc-def ,name
                                   (formals ,@resolved-formals)
                                   ,resolved-ret
                                   ,@(if resolved-body (list resolved-body) '()))))
                  (env-bind! env nkey resolved)
                  resolved))
               ((proc-forward proc-external)
                ;; Bind procedure name so it can be referenced
                (env-bind! env (sexp-name (cadr item)) item)
                item)
               ((reveal-partial)
                ;; Subtype claims: resolve the super-type expression
                (let* ((type-name (sexp-name (cadr item)))
                       (super-type-raw (caddr item))
                       (super-type (resolve-type super-type-raw env))
                       (port-map (if (> (length item) 3) (cadddr item) '())))
                  `(reveal-partial ,type-name ,super-type ,@(if (null? port-map) '() (list port-map)))))
               (else
                ;; For everything else (chp, subcells, reveal, process,
                ;; func-def bodies, etc.), walk the tree and resolve
                ;; type expressions and ident references to generic params.
                (subst-generic-params item env)))))
       body))

;; Deep walk: substitute generic parameter values throughout an
;; S-expression tree.  Resolves (ident "E") → 8 when E=8 is in
;; env, and evaluates type width expressions.
(define (subst-generic-params sexp env)
  (cond
   ((not (pair? sexp)) sexp)
   (else
    (let ((tag (car sexp)))
      (case tag
        ;; Type expressions: resolve via resolve-type
        ;; New: integer, boolean, string
        ((integer boolean string
          bits-type sbits-type nat-sugar-type int-sugar-type
          nat-type int-type record-type array-type set-type
          channel-type)
         (resolve-type sexp env))
        ;; New AST: (id name) — try to resolve to a value
        ((id)
         (let ((v (eval-const sexp env)))
           (if (number? v) v v)))  ;; bare number in new format
        ;; Legacy: (ident "name")
        ((ident)
         (let ((v (eval-const sexp env)))
           (if (number? v) v v)))
        ;; Qualified names: try to resolve
        ((qualified member-access field-access)
         (let ((v (eval-const sexp env)))
           (if (number? v) v v)))
        ;; Arithmetic on possibly-symbolic operands: evaluate
        ;; New: + - * / % ** << >>, Legacy: add sub mul div mod exp lshift rshift
        ((+ - * / % ** << >>
          add sub mul div mod exp lshift rshift)
         (let ((v (eval-const sexp env)))
           (if (number? v) v
               ;; Can't fully evaluate — recurse into operands
               (cons tag (map (lambda (x) (subst-generic-params x env))
                              (cdr sexp))))))
        ;; Default: recurse into children
        (else
         (cons (subst-generic-params (car sexp) env)
               (map (lambda (x) (subst-generic-params x env))
                    (cdr sexp)))))))))

;; Get port info for a revealed process type from the interface
(define (get-port-info mod-name type-name global-env mod-decl)
  ;; Try to find the interface that this module exports
  (let* ((exports-clause (find-exports mod-decl))
         (intf-names (if exports-clause
                        (map qname-base-name (cdr exports-clause))
                        (list mod-name))))
    ;; Look through each exported interface for the type
    (let loop ((names intf-names))
      (if (null? names)
          '(ports)  ;; no ports found
          (let* ((ir (env-lookup global-env (sexp-name (car names))))
                 ;; Extract type-decl: from interface-record or raw sexp
                 (type-decl
                  (cond
                   ;; Standard: interface-record with bindings
                   ((and ir (interface-record? ir))
                    (interface-record-lookup ir type-name))
                   ;; Generic/raw interface sexp: search body for type-opaque
                   ((and ir (pair? ir)
                         (memq (car ir) '(generic-interface interface)))
                    (let ((body (if (eq? (car ir) 'generic-interface)
                                    (cdddr ir)  ;; skip name, params
                                    (cddr ir)))) ;; skip name
                      (find-type-opaque-by-name type-name body)))
                   (else #f))))
            (if (and type-decl (pair? type-decl)
                     (memq (car type-decl) '(type-opaque type-def)))
                (let ((proc-type (caddr type-decl)))
                  (if (and (pair? proc-type) (eq? (car proc-type) 'process-type))
                      ;; Resolve port types against global env
                      `(ports ,@(map (lambda (p)
                                       (if (and (pair? p) (eq? (car p) 'port))
                                           `(port ,(cadr p) ,(caddr p)
                                                  ,(resolve-type (cadddr p) global-env))
                                           p))
                                     (cdr proc-type)))
                      '(ports)))
                (loop (cdr names))))))))

;; Find the (exports ...) clause in a module decl
(define (find-exports mod-decl)
  (let loop ((items (cddr mod-decl)))
    (cond
     ((null? items) #f)
     ((and (pair? (car items)) (eq? (car (car items)) 'exports))
      (car items))
     (else (loop (cdr items))))))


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
                 (let* ((mod-name (sexp-name (cadr entry)))
                        (type-name (sexp-name (caddr entry)))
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
                   (eq? (sexp-name (cadr e)) (sexp-name mod-name)))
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
;; ===================================================================

;; Check if a function body contains channel operations (send/recv)
(define (proc-has-channel-op? proc-sexp)
  (let ((body (if (> (length proc-sexp) 4) (list-ref proc-sexp 4) '())))
    (func-body-has-chan-op? body)))

(define (func-body-has-chan-op? expr)
  (cond
   ((not (pair? expr)) #f)
   ((memq (car expr) '(send recv)) #t)
   (else (any func-body-has-chan-op? (cdr expr)))))

(define (any pred lst)
  (cond ((null? lst) #f)
        ((pred (car lst)) #t)
        (else (any pred (cdr lst)))))

;; Check that revealed process has all ports declared in the interface
;; Check that a revealed type name is declared in an exported interface
(define (check-reveal-in-exports! type-name mod-name mod-decl global-env)
  (let ((exports-clause (find-exports mod-decl)))
    (if exports-clause
        ;; Module has explicit exports — check each exported interface
        (let ((found #f))
          (for-each
           (lambda (export-entry)
             (let* ((intf-name
                     (cond
                      ((string? export-entry) (string->symbol export-entry))
                      ((symbol? export-entry) export-entry)
                      ((and (pair? export-entry)
                            (memq (car export-entry) '(ident id)))
                       (cadr export-entry))
                      ((and (pair? export-entry)
                            (memq (car export-entry)
                                  '(qualified instantiated inst-qualified)))
                       (sexp-name (cadr export-entry)))
                      (else #f)))
                    (ir (if intf-name
                            (or (env-lookup global-env intf-name)
                                (env-lookup-import global-env intf-name))
                            #f)))
               (cond
                ;; Standard interface-record
                ((and ir (interface-record? ir))
                 (if (interface-record-lookup ir type-name)
                     (set! found #t)))
                ;; Raw generic-interface or interface sexp
                ((and ir (pair? ir)
                      (memq (car ir) '(generic-interface interface)))
                 (let ((body (if (eq? (car ir) 'generic-interface)
                                 (cdddr ir) (cddr ir))))
                   (if (find-type-opaque-by-name type-name body)
                       (set! found #t)))))))
           (cdr exports-clause))
          (if (not found)
              (elab-error (string-append
               "Semantic error: module '" mod-name "' reveals type '"
               type-name "' which is not declared in any exported interface.")))))))

;; Collect all port names used in send/recv in a CHP body (deep search)
(define (collect-used-ports sexp)
  (cond
   ((not (pair? sexp)) '())
   ((memq (car sexp) '(send recv))
    (let ((port-expr (cadr sexp)))
      (cond
       ((and (pair? port-expr) (memq (car port-expr) '(ident id)))
        (list (sexp-name (cadr port-expr))))
       (else '()))))
   (else
    (let loop ((items sexp) (acc '()))
      (if (null? items) acc
          (loop (cdr items)
                (append acc (collect-used-ports (car items)))))))))

(define (check-reveal-ports! mod-name type-name port-info blocks global-env)
  ;; port-info is (ports (port "name" dir type) ...) from the interface
  ;; blocks are the resolved process body blocks
  (let ((intf-ports (if (and (pair? port-info) (eq? (car port-info) 'ports))
                        (cdr port-info) '()))
        ;; Find explicit ports in the process body
        (revealed-ports
         (let find-ports ((items blocks))
           (cond
            ((null? items) '())
            ((and (pair? (car items)) (eq? (car (car items)) 'ports))
             (cdr (car items)))
            ((and (pair? (car items)) (eq? (car (car items)) 'process-type))
             (cdr (car items)))
            (else (find-ports (cdr items)))))))
    (cond
     ;; Explicit ports in reveal — compare directly
     ((pair? revealed-ports)
      (for-each
       (lambda (ip)
         (if (and (pair? ip) (eq? (car ip) 'port))
             (let ((pkey (sexp-name (cadr ip)))
                   (pname (sexp-name (cadr ip))))
               (if (not (find (lambda (rp)
                                (and (pair? rp) (eq? (car rp) 'port)
                                     (eq? (sexp-name (cadr rp)) pkey)))
                              revealed-ports))
                   (elab-warning (string-append
                    "Revealed process type '" type-name
                    "' is missing port '" pname
                    "' declared in interface '" mod-name
                    "' (may be delegated via subcell bindings)."))))))
       intf-ports))
     ;; No explicit ports — check CHP body uses all interface ports
     ((pair? intf-ports)
      (let ((used (collect-used-ports blocks)))
        (for-each
         (lambda (ip)
           (if (and (pair? ip) (eq? (car ip) 'port)
                    (not (eq? (car ip) 'strap-port)))
               (let ((pname (sexp-name (cadr ip))))
                 (if (not (member pname used))
                     (elab-warning (string-append
                      "Revealed process type '" type-name
                      "' is missing port '" pname
                      "' declared in interface '" mod-name
                      "' (may be delegated via subcell bindings)."))))))
         intf-ports))))))

;; Check for non-pure const: if const calls an impure function
(define (check-const-purity! name val-expr env)
  (if (and (pair? val-expr) (memq (car val-expr) '(call apply)))
      (let* ((raw-name (cadr val-expr))
             (func-name (cond
                         ((string? raw-name) (string->symbol raw-name))
                         ((symbol? raw-name) raw-name)
                         ((and (pair? raw-name) (memq (car raw-name) '(ident id)))
                          (cadr raw-name))
                         (else #f)))
             (func-def (if func-name (env-lookup env func-name) #f)))
        ;; Check if impure (has channel ops)
        (if (and func-name
                 (env-lookup env (string->symbol (string-append "__impure__" func-name))))
            (elab-error (string-append
             "Semantic error: procedure '" func-name
             "' performs channel operations and cannot be called "
             "at elaboration time in a const declaration.")))
        ;; Check if external (not a built-in)
        (if (and func-name func-def (pair? func-def)
                 (memq (car func-def) '(func-external proc-external)))
            (elab-error (string-append
             "Semantic error: external function '" func-name
             "': not in built-in registry. Cannot evaluate at elaboration time."))))))

;; env-lookup-local is defined in env.scm — do NOT redefine here.
;; The env is a vector, not a pair. (Removed incorrect shadowing definition.)

;; Resolve instance ports from a process type
(define (resolve-instance-ports proc-type global-env)
  ;; proc-type might be (qualified-type "Intf" "T"), (named-type "T"),
  ;; or (field-access (ident "Intf") "T")
  (define (lookup-ports intf-name type-name)
    (let ((ir (or (env-lookup global-env (sexp-name intf-name))
                  (env-lookup-import global-env intf-name))))
      (if (and ir (interface-record? ir))
          (let ((td (interface-record-lookup ir type-name)))
            (if (and td (pair? td) (memq (car td) '(type-opaque type-def)))
                (let ((pt (caddr td)))
                  (if (and (pair? pt) (eq? (car pt) 'process-type))
                      (cdr pt)
                      #f))
                #f))
          #f)))
  (cond
   ((and (pair? proc-type) (eq? (car proc-type) 'qualified-type))
    (lookup-ports (cadr proc-type) (caddr proc-type)))
   ;; member-access: (member-access (id Intf) T) — new AST
   ((and (pair? proc-type) (eq? (car proc-type) 'member-access))
    (let ((intf-name (sexp-name (cadr proc-type)))
          (type-name (caddr proc-type)))
      (lookup-ports intf-name type-name)))
   ;; field-access: (field-access (ident "Intf") "T") — legacy
   ((and (pair? proc-type) (eq? (car proc-type) 'field-access))
    (let ((intf-name (sexp-name (cadr proc-type)))
          (type-name (caddr proc-type)))
      (lookup-ports intf-name type-name)))
   ;; named-type: look up in global-env
   ((and (pair? proc-type) (eq? (car proc-type) 'named-type))
    (let ((v (env-lookup global-env (sexp-name (cadr proc-type)))))
      (if (and v (pair? v) (memq (car v) '(type-opaque type-def)))
          (let ((pt (caddr v)))
            (if (and (pair? pt) (eq? (car pt) 'process-type))
                (cdr pt) #f))
          #f)))
   (else #f)))

;; Check port bindings match expected types.
;; Relaxed to assignability: same type family is OK (bits↔bits truncates,
;; nat↔nat OK if range is subset).  Family mismatch is rejected.
;; Direction must match exactly (checked separately in direction tracking).
(define (check-port-bindings! inst-name ports bindings type-env mod-name)
  (let loop ((ps ports) (bs bindings) (idx 0))
    (if (and (pair? ps) (pair? bs))
        (let* ((port (car ps))
               (binding (car bs))
               (port-name (if (and (pair? port) (eq? (car port) 'port))
                             (cadr port) "?"))
               (port-dir  (if (and (pair? port) (eq? (car port) 'port))
                             (caddr port) #f))
               (port-type (if (and (pair? port) (eq? (car port) 'port))
                             (cadddr port) #f))
               (bind-name (expr->simple-name binding))
               (bind-type (if bind-name (env-lookup type-env bind-name) #f)))
          ;; Resolve types
          (if (and port-type bind-type)
              (let* ((pt (resolve-type-fully port-type type-env))
                     (bt (resolve-type-fully (unwrap-type bind-type) type-env)))
                (if (and (pair? pt) (pair? bt)
                         (concrete-type? pt) (concrete-type? bt)
                         (not (equal? pt bt)))
                    ;; Types differ — check assignability
                    (let ((compat (assignment-compat pt bt)))
                      (if (eq? compat 'error)
                          (elab-error (string-append
                           "Type error: channel '" (if bind-name bind-name "?")
                           "' carries " (type->string bt)
                           " but port '" port-name
                           "' of instance '" inst-name
                           "' expects " (type->string pt)
                           ". Incompatible type families.")))))))
          (loop (cdr ps) (cdr bs) (+ idx 1))))))

;; Check encoding injectivity (for bad_enum_encoding)
(define (check-encoding-injective! type-name encoding)
  (if (and (pair? encoding) (eq? (car encoding) 'encoding-explicit))
      (let ((mappings (cdr encoding)))
        (let loop ((ms mappings) (seen '()))
          (if (pair? ms)
              (let* ((m (car ms))
                     (val (if (and (pair? m) (pair? (cdr m))) (cadr m) #f)))
                (if (and val (member val seen))
                    (elab-error (string-append
                     "Explicit encoding for type '"
                     type-name "' is not injective."))
                    (loop (cdr ms) (if val (cons val seen) seen)))))))))

;; Check that a revealed process has matching ports
;; (stale check-reveal-ports! removed — using the 5-arg version above)

