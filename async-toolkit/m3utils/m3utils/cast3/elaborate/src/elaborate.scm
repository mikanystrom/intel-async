; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; elaborate.scm — CAST-3 elaboration pipeline
;;
;; Input:  S-expression from the parser (cast3-file ...)
;; Output: flat process graph — all generics resolved, all types
;;         concrete, all subcells expanded.
;;
;; Depends on: types.scm, env.scm, generics.scm
;;
;; Load order:
;;   (load "types.scm")
;;   (load "env.scm")
;;   (load "generics.scm")
;;   (load "elaborate.scm")
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Portable `when` (may already be defined by generics.scm)
;; (define when (macro (test . body) `(if ,test (begin ,@body))))


;; ===================================================================
;; Multi-file import resolution
;; ===================================================================
;;
;; When `import Foo` is encountered and Foo is not in the current
;; environment, the elaborator searches for a file named `foo.cast3`
;; (lowercased) in the search path, parses it with cast3fe, and
;; merges its declarations into the environment.
;;
;; Search path: *elab-search-path* is a list of directory strings.
;; Default: the directory of the input file.
;; Additional directories can be added with -I flags.

(define *elab-search-path* '("."))
(define *elab-parser-cmd* "cast3fe")   ;; overridable
(define *elab-parsed-files* '())       ;; cache: ((name . sexp) ...)
(define *elab-loading-files* '())      ;; cycle detection: list of names

(define NL-elab (string #\newline))

;; Set the search path (call before elaborate)
(define (elab-set-search-path! dirs)
  (set! *elab-search-path* dirs))

;; Set the parser command (call before elaborate)
(define (elab-set-parser! cmd)
  (set! *elab-parser-cmd* cmd))

;; Convert PascalCase interface name to snake_case filename
;; SHA256Types → sha256_types, HalfFP → half_fp, GCDTypes → gcd_types
;; Convert PascalCase to snake_case:
;;   SHA256Types → sha256_types
;;   HalfFP → half_fp
;;   GCDTypes → gcd_types
;; Rule: insert _ before an uppercase letter if either:
;;   (a) the previous char was lowercase/digit, OR
;;   (b) the previous char was uppercase AND the next char is lowercase
;;       (handles "GCDTypes" → "GCD_Types" → "gcd_types")
(define (interface-name->filename name)
  (let* ((chars (string->list name))
         (len (length chars)))
    (let loop ((i 0) (acc '()))
      (if (>= i len)
          (string-append (list->string (reverse acc)) ".cast3")
          (let* ((c (list-ref chars i))
                 (is-upper (and (char>=? c #\A) (char<=? c #\Z)))
                 (lower (if is-upper
                            (integer->char (+ (char->integer c) 32))
                            c))
                 (prev-lower (and (> i 0)
                                  (let ((p (list-ref chars (- i 1))))
                                    (or (and (char>=? p #\a) (char<=? p #\z))
                                        (and (char>=? p #\0) (char<=? p #\9))))))
                 (next-lower (and (< (+ i 1) len)
                                  (let ((n (list-ref chars (+ i 1))))
                                    (and (char>=? n #\a) (char<=? n #\z)))))
                 (prev-upper (and (> i 0)
                                  (let ((p (list-ref chars (- i 1))))
                                    (and (char>=? p #\A) (char<=? p #\Z)))))
                 (need-sep (and is-upper
                                (> i 0)
                                (or prev-lower
                                    (and prev-upper next-lower)))))
            (if need-sep
                (loop (+ i 1) (cons lower (cons #\_ acc)))
                (loop (+ i 1) (cons lower acc))))))))

;; Find a file in the search path
(define (find-file-in-path filename)
  (let loop ((dirs *elab-search-path*))
    (if (null? dirs) #f
        (let ((path (string-append (car dirs) "/" filename)))
          (if (file-exists? path) path
              (loop (cdr dirs)))))))

;; Check if a file exists (mscheme-compatible)
(define (file-exists? path)
  (let ((result #t))
    (unwind-protect
      (let ((p (open-input-file path)))
        (close-input-port p))
      #t   ;; cleanup: nothing
      (set! result #f))  ;; error handler: file doesn't exist
    result))

;; Parse a .cast3 file by invoking cast3fe
(define (parse-cast3-file path)
  (let* ((cmd (string-append *elab-parser-cmd* " " path))
         ;; Use a temp file for the parser output
         (tmp-path (string-append "/tmp/elab_import_" (number->string (length *elab-parsed-files*)) ".sexp"))
         (ret (system (string-append cmd " > " tmp-path " 2>/dev/null"))))
    (if (= ret 0)
        (call-with-input-file tmp-path (lambda (p) (read p)))
        (begin
          (display (string-append "elaborate: parse failed for " path NL-elab))
          #f))))

;; system: run a shell command (mscheme provides this)
;; If mscheme doesn't have system, we fall back to reading a pre-parsed file.

;; Resolve an import: find the file, parse it, register declarations.
;; Returns #t if the import was resolved, #f otherwise.
(define (resolve-file-import! name global-env)
  ;; Check if already loaded
  (let ((cached (assoc name *elab-parsed-files*)))
    (if cached
        #t  ;; already loaded
        ;; Check for import cycle
        (if (member name *elab-loading-files*)
            (begin
              (display (string-append "elaborate: import cycle detected: " name NL-elab))
              #f)
            ;; Find and parse the file (try snake_case then PascalCase)
            (let* ((filename (interface-name->filename name))
                   (path (or (find-file-in-path filename)
                             (find-file-in-path (string-append name ".cast3")))))
              (if (not path)
                  #f  ;; file not found, not an error (might be in same file)
                  (begin
                    ;; Mark as loading (cycle detection)
                    (set! *elab-loading-files* (cons name *elab-loading-files*))
                    (let ((sexp (parse-cast3-file path)))
                      ;; Remove from loading stack
                      (set! *elab-loading-files*
                            (filter (lambda (x) (not (string=? x name)))
                                    *elab-loading-files*))
                      (if (not sexp)
                          #f
                          (begin
                            ;; Cache the parsed file
                            (set! *elab-parsed-files*
                                  (cons (cons name sexp) *elab-parsed-files*))
                            ;; Register all declarations from the file
                            (register-file-decls! sexp global-env)
                            #t))))))))))

;; Register all top-level declarations from a parsed file into env
(define (register-file-decls! file-sexp global-env)
  (if (and (pair? file-sexp) (eq? (car file-sexp) 'cast3-file))
      (for-each
       (lambda (decl)
         (if (pair? decl)
             (case (car decl)
               ((interface)
                (let ((ir (build-interface-record decl global-env)))
                  (env-bind! global-env (cadr decl) ir)
                  (env-import! global-env ir)))
               ((generic-interface)
                (env-bind! global-env
                           (string-append "generic-interface:" (cadr decl)) decl)
                (env-bind! global-env (cadr decl) decl))
               ((generic-module)
                (env-bind! global-env
                           (string-append "generic-module:" (cadr decl)) decl)
                (env-bind! global-env (cadr decl) decl))
               ((interface-inst)
                ;; Process generic instantiation from imported file
                (process-interface-inst! decl global-env))
               ((module) #f)  ;; modules from imports: skip for now
               (else #f))))
       (cdr file-sexp))))

;; Process an interface-inst from an imported file
(define (process-interface-inst! decl global-env)
  (let* ((inst-name (cadr decl))
         (gen-name (caddr decl))
         (actuals-clause (cadddr decl))
         (raw-actuals (cdr actuals-clause))
         (generic (or (env-lookup global-env
                                  (string-append "generic-interface:" gen-name))
                      (env-lookup global-env gen-name))))
    (if (not generic)
        (display (string-append "elaborate: generic not found for inst: "
                                gen-name NL-elab))
        (let* ((params-clause (caddr generic))
               (formals (cdr params-clause))
               (evaled-actuals (map (lambda (a) (eval-const a global-env))
                                    raw-actuals))
               (subst-env (make-env global-env)))
          (for-each
           (lambda (formal actual)
             (let ((kind (car formal))
                   (name (cadr formal)))
               (case kind
                 ((param-interface)
                  (if (interface-record? actual)
                      (env-import! subst-env actual name)
                      (let ((ir (env-lookup global-env
                                            (if (string? actual) actual
                                                (if (and (pair? actual)
                                                         (eq? (car actual) 'ident))
                                                    (cadr actual) "")))))
                        (if (and ir (interface-record? ir))
                            (env-import! subst-env ir name)
                            (env-bind! subst-env name actual)))))
                 (else (env-bind! subst-env name actual)))))
           formals evaled-actuals)
          (let* ((body (cdddr generic))
                 (resolved-body (resolve-generic-body body subst-env))
                 (inst-sexp `(interface ,inst-name ,@resolved-body))
                 (ir (build-interface-record inst-sexp global-env)))
            (env-bind! global-env inst-name ir)
            (env-import! global-env ir))))))


;; ===================================================================
;; Constant expression evaluator
;; ===================================================================
;;
;; Evaluates elaboration-time expressions to concrete values.
;; Returns a Scheme number/boolean/string, or the original sexp
;; if it cannot be reduced.

(define (eval-const expr env)
  (cond
   ((number? expr) expr)
   ((boolean? expr) expr)
   ((string? expr) expr)

   ((not (pair? expr)) expr)

   (else
    (let ((tag (car expr)))
      (case tag
        ((int-lit)  (cadr expr))
        ((hex-lit)  (cadr expr))
        ((bool-lit) (cadr expr))
        ((string-lit) (cadr expr))

        ((ident)
         (let ((v (env-lookup env (cadr expr))))
           (if v
               (if (and (pair? v) (eq? (car v) 'const-def))
                   (eval-const (caddr v) env)
                   (if (number? v) v
                       (if (boolean? v) v v)))
               expr)))

        ((qualified)
         (let ((v (env-lookup-qualified env (cadr expr) (caddr expr))))
           (if v
               (if (and (pair? v) (eq? (car v) 'const-def))
                   (eval-const (caddr v) env)
                   (if (number? v) v
                       (if (boolean? v) v v)))
               expr)))

        ((add)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (+ a b)
               `(add ,a ,b))))

        ((sub)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (- a b)
               `(sub ,a ,b))))

        ((mul)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (* a b)
               `(mul ,a ,b))))

        ((div)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (quotient a b)
               `(div ,a ,b))))

        ((mod)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (remainder a b)
               `(mod ,a ,b))))

        ((exp)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (expt a b)
               `(exp ,a ,b))))

        ((neg)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a) (- a) `(neg ,a))))

        ((not)
         (let ((a (eval-const (cadr expr) env)))
           (if (boolean? a) (not a) `(not ,a))))

        ((and)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-and a b)
               `(and ,a ,b))))

        ((or)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-ior a b)
               `(or ,a ,b))))

        ((xor)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-xor a b)
               `(xor ,a ,b))))

        ((eq)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (= a b)
               `(eq ,a ,b))))

        ((lt)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (< a b)
               `(lt ,a ,b))))

        ((gt)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (> a b)
               `(gt ,a ,b))))

        ((le)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (<= a b)
               `(le ,a ,b))))

        ((ge)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (>= a b)
               `(ge ,a ,b))))

        ((lshift)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a b)
               `(lshift ,a ,b))))

        ((rshift)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a (- b))
               `(rshift ,a ,b))))

        ;; bitsize / bytesize on a type expression
        ((bitsize)
         (let ((ty (resolve-type (cadr expr) env)))
           (let ((bs (bitsize ty)))
             (if bs bs `(bitsize ,ty)))))

        ((bytesize)
         (let ((ty (resolve-type (cadr expr) env)))
           (let ((bs (bytesize ty)))
             (if bs bs `(bytesize ,ty)))))

        ;; first / last on a type
        ((first)
         (let ((ty (resolve-type (cadr expr) env)))
           (cond ((nat-type? ty) (range-lo ty))
                 ((int-type? ty) (range-lo ty))
                 ((enum-type? ty) 0)
                 (else `(first ,ty)))))

        ((last)
         (let ((ty (resolve-type (cadr expr) env)))
           (cond ((nat-type? ty) (range-hi ty))
                 ((int-type? ty) (range-hi ty))
                 ((enum-type? ty) (- (enum-count ty) 1))
                 (else `(last ,ty)))))

        ;; Function calls: (call "name" arg1 arg2 ...)
        ((call)
         (let* ((func-name (cadr expr))
                (raw-args (cddr expr))
                (evaled-args (map (lambda (a) (eval-const a env)) raw-args))
                (func (env-lookup env func-name)))
           (eval-func-call func-name func evaled-args env expr)))

        ;; Qualified calls: (call-qualified "Intf" "name" arg1 ...)
        ((call-qualified)
         (let* ((intf-name (cadr expr))
                (func-name (caddr expr))
                (raw-args (cdddr expr))
                (evaled-args (map (lambda (a) (eval-const a env)) raw-args))
                (func (env-lookup-qualified env intf-name func-name)))
           (eval-func-call (string-append intf-name "." func-name)
                           func evaled-args env expr)))

        ;; Anything else — try to recurse
        (else expr))))))


;; ===================================================================
;; Function call evaluation (elaboration-time)
;; ===================================================================
;;
;; Evaluates function calls at elaboration time.
;; Three cases:
;;   1. func-def with a body — interpret the body
;;   2. func-external — look up in the built-in registry
;;   3. Not found — error

(define (eval-func-call display-name func evaled-args env fallback-expr)
  (cond
   ;; func-def: interpret the body with args bound
   ((and func (pair? func) (eq? (car func) 'func-def))
    (eval-func-def func evaled-args env))
   ;; func-external: look up in built-in registry
   ((and func (pair? func) (eq? (car func) 'func-external))
    (eval-builtin-func (cadr func) evaled-args env fallback-expr))
   ;; Not a function — try built-in by name anyway
   ((not func)
    (eval-builtin-func display-name evaled-args env fallback-expr))
   ;; Something else in env (e.g., a value) — return unevaluated
   (else fallback-expr)))

;; Evaluate a func-def body with arguments bound.
;; (func-def "name" (formals (formal "a" - type) ...) return-type body)
(define (eval-func-def func-sexp evaled-args env)
  (let* ((name (cadr func-sexp))
         (formals-clause (caddr func-sexp))
         (formals (cdr formals-clause))
         (body (car (cddddr func-sexp)))  ;; fifth element
         ;; Create a sub-environment with args bound
         (call-env (make-env env)))
    ;; Bind each formal to its actual value
    (let bind-loop ((fs formals) (as evaled-args))
      (if (and (pair? fs) (pair? as))
          (let* ((formal (car fs))
                 (formal-name (cadr formal)))
            (env-bind! call-env formal-name (car as))
            (bind-loop (cdr fs) (cdr as)))))
    ;; Bind the function name as a variable (for result assignment)
    (env-bind! call-env name #f)
    ;; Interpret the body
    (eval-func-body body name call-env)))

;; Interpret a function body (selection or assignment sequence).
;; Returns the value assigned to the function-name variable.
(define (eval-func-body body func-name env)
  (cond
   ;; Selection: evaluate guards and take the first true branch
   ((and (pair? body) (eq? (car body) 'sel))
    (let loop ((guards (cdr body)))
      (if (null? guards) #f
          (let* ((g (car guards))
                 (cond-expr (cadr g))
                 (body-stmts (cddr g))
                 (cond-val (eval-const cond-expr env)))
            (if (eq? cond-val #t)
                ;; Execute body statements, return func result
                (begin
                  (for-each (lambda (s) (eval-func-stmt s func-name env))
                            body-stmts)
                  (let ((result (env-lookup env func-name)))
                    (if result result #f)))
                (loop (cdr guards)))))))
   ;; Sequence of statements
   ((and (pair? body) (eq? (car body) 'seq))
    (for-each (lambda (s) (eval-func-stmt s func-name env))
              (cdr body))
    (let ((result (env-lookup env func-name)))
      (if result result #f)))
   ;; Single assignment
   ((and (pair? body) (eq? (car body) 'assign))
    (eval-func-stmt body func-name env)
    (let ((result (env-lookup env func-name)))
      (if result result #f)))
   ;; Direct expression (shorthand)
   (else (eval-const body env))))

;; Execute a function body statement (assign only)
(define (eval-func-stmt stmt func-name env)
  (if (and (pair? stmt) (eq? (car stmt) 'assign))
      (let* ((lhs (cadr stmt))
             (rhs (caddr stmt))
             (lhs-name (if (and (pair? lhs) (eq? (car lhs) 'ident))
                           (cadr lhs) #f))
             (val (eval-const rhs env)))
        (if lhs-name
            (env-bind! env lhs-name val)))))


;; ===================================================================
;; Built-in function registry (for func-external)
;; ===================================================================
;;
;; These are elaboration-time built-in functions that don't require
;; a CHP body. They're used when a func-external is called, or when
;; a function name is called but no func-def is in scope.

(define (eval-builtin-func name args env fallback)
  (cond
   ;; log2(N) — ceiling log-base-2
   ((equal? name "log2")
    (if (and (= (length args) 1) (number? (car args)))
        (ceiling-log2-builtin (car args))
        fallback))
   ;; max(a, b)
   ((equal? name "max")
    (if (and (= (length args) 2) (number? (car args)) (number? (cadr args)))
        (max (car args) (cadr args))
        fallback))
   ;; min(a, b)
   ((equal? name "min")
    (if (and (= (length args) 2) (number? (car args)) (number? (cadr args)))
        (min (car args) (cadr args))
        fallback))
   ;; bitsize(T) — T is a type, compute bit width
   ((equal? name "bitsize")
    (if (= (length args) 1)
        (let ((ty (resolve-type (car args) env)))
          (let ((bs (bitsize ty)))
            (if bs bs fallback)))
        fallback))
   ;; bytesize(T) — ceil(bitsize(T)/8)
   ((equal? name "bytesize")
    (if (= (length args) 1)
        (let ((ty (resolve-type (car args) env)))
          (let ((bs (bytesize ty)))
            (if bs bs fallback)))
        fallback))
   ;; pow(base, exp) — integer exponentiation
   ((equal? name "pow")
    (if (and (= (length args) 2) (number? (car args)) (number? (cadr args)))
        (expt (car args) (cadr args))
        fallback))
   ;; abs(n) — absolute value
   ((equal? name "abs")
    (if (and (= (length args) 1) (number? (car args)))
        (abs (car args))
        fallback))
   ;; Unknown external — error
   (else
    (elab-error (string-append
     "external function '" name "': not in built-in registry"))
    fallback)))

;; ceiling-log2 for built-in (handles 0 and 1)
(define (ceiling-log2-builtin n)
  (cond ((<= n 0) 0)
        ((<= n 1) 0)
        (else (let loop ((k 0) (p 1))
                (if (>= p n) k
                    (loop (+ k 1) (* p 2)))))))


;; ===================================================================
;; Type resolver — concretize type expressions
;; ===================================================================
;;
;; Resolves type expressions into concrete types:
;;   (nat-sugar-type (int-lit 8))  → (nat-type 0 255)
;;   (bits-type (int-lit 8))       → (bits-type 8)
;;   (bits-type (ident "W"))       → (bits-type 8) if W=8 in env
;;   (named-type "T")              → looked up from env
;;   (qualified-type "I" "T")      → looked up from env

(define (resolve-type texpr env)
  (cond
   ((not (pair? texpr)) texpr)
   (else
    (let ((tag (car texpr)))
      (case tag
        ((bool-type)  texpr)
        ((int-unbounded) texpr)
        ((nat-unbounded) texpr)

        ((nat-sugar-type)
         ;; nat[W] = nat[0 .. 2^W - 1]
         (let ((w (eval-const (cadr texpr) env)))
           (if (number? w)
               `(nat-type 0 ,(- (expt 2 w) 1))
               `(nat-sugar-type ,w))))

        ((int-sugar-type)
         ;; int[W] = int[-2^(W-1) .. 2^(W-1)-1]
         (let ((w (eval-const (cadr texpr) env)))
           (if (number? w)
               `(int-type ,(- (expt 2 (- w 1))) ,(- (expt 2 (- w 1)) 1))
               `(int-sugar-type ,w))))

        ((nat-type)
         (let ((lo (eval-const (cadr texpr) env))
               (hi (eval-const (caddr texpr) env)))
           `(nat-type ,lo ,hi)))

        ((int-type)
         (let ((lo (eval-const (cadr texpr) env))
               (hi (eval-const (caddr texpr) env)))
           `(int-type ,lo ,hi)))

        ((bits-type)
         (let ((w (eval-const (cadr texpr) env)))
           `(bits-type ,w)))

        ((sbits-type)
         (let ((w (eval-const (cadr texpr) env)))
           `(sbits-type ,w)))

        ((record-type)
         `(record-type ,@(map (lambda (f)
                                (if (and (pair? f) (eq? (car f) 'field))
                                    `(field ,(cadr f)
                                            ,(resolve-type (caddr f) env))
                                    f))
                              (cdr texpr))))

        ((enum-type) texpr)

        ((set-type)
         `(set-type ,(resolve-type (cadr texpr) env)))

        ((array-type)
         (let ((lo (eval-const (cadr texpr) env))
               (hi (eval-const (caddr texpr) env))
               (elem (resolve-type (cadddr texpr) env)))
           `(array-type ,lo ,hi ,elem)))

        ((channel-type)
         `(channel-type ,(resolve-type (cadr texpr) env)))

        ((process-type)
         `(process-type ,@(map (lambda (p)
                                 (if (and (pair? p) (eq? (car p) 'port))
                                     `(port ,(cadr p) ,(caddr p)
                                            ,(resolve-type (cadddr p) env))
                                     p))
                               (cdr texpr))))

        ((branded-type)
         `(branded-type ,(resolve-type (cadr texpr) env)))

        ((represents-type)
         `(represents-type ,(resolve-type (cadr texpr) env)
                           ,(caddr texpr)))

        ((named-type)
         (let ((v (env-lookup env (cadr texpr))))
           (cond
            ((not v) texpr)
            ;; If it resolves to a type-def, extract the type
            ((and (pair? v) (eq? (car v) 'type-def))
             (resolve-type (caddr v) env))
            ;; If it resolves to a type-opaque, keep as process-type
            ((and (pair? v) (eq? (car v) 'type-opaque))
             (resolve-type (caddr v) env))
            ;; If it resolves to a type-branded declaration, the type itself
            ;; is branded — return the ORIGINAL declaration object as a
            ;; branded-type.  This preserves identity: each type-branded
            ;; declaration creates a distinct branded type.
            ((and (pair? v) (eq? (car v) 'type-branded))
             v)  ;; return the declaration itself as the "type" — identity-based
            ;; If it's already a concrete type, return it
            ((and (pair? v) (concrete-type? v)) v)
            (else texpr))))

        ((qualified-type)
         (let ((v (env-lookup-qualified env (cadr texpr) (caddr texpr))))
           (cond
            ((not v) texpr)
            ((and (pair? v) (eq? (car v) 'type-def))
             (resolve-type (caddr v) env))
            ((and (pair? v) (eq? (car v) 'type-opaque))
             (resolve-type (caddr v) env))
            ((and (pair? v) (eq? (car v) 'type-branded))
             v)  ;; return declaration object for identity-based comparison
            ((and (pair? v) (concrete-type? v)) v)
            (else texpr))))

        ;; Value that's been substituted (a raw number) — return as-is
        (else
         (if (number? texpr) texpr texpr)))))))


;; ===================================================================
;; Expression concretizer — resolve idents and types in CHP exprs
;; ===================================================================

(define (resolve-expr expr env)
  (cond
   ((not (pair? expr)) expr)
   (else
    (let ((tag (car expr)))
      (case tag
        ;; Literals — pass through
        ((int-lit hex-lit bool-lit string-lit) expr)

        ;; Ident — try to resolve if it's a const
        ((ident)
         (let ((v (env-lookup env (cadr expr))))
           (cond
            ((not v) expr)
            ((number? v) `(int-lit ,v))
            ((boolean? v) `(bool-lit ,v))
            ((and (pair? v) (eq? (car v) 'const-def))
             (let ((cv (eval-const (caddr v) env)))
               (cond ((number? cv) `(int-lit ,cv))
                     ((boolean? cv) `(bool-lit ,cv))
                     (else expr))))
            (else expr))))

        ;; Qualified — resolve const
        ((qualified)
         (let ((v (env-lookup-qualified env (cadr expr) (caddr expr))))
           (cond
            ((not v) expr)
            ((number? v) `(int-lit ,v))
            ((boolean? v) `(bool-lit ,v))
            ((and (pair? v) (eq? (car v) 'const-def))
             (let ((cv (eval-const (caddr v) env)))
               (cond ((number? cv) `(int-lit ,cv))
                     ((boolean? cv) `(bool-lit ,cv))
                     (else expr))))
            (else expr))))

        ;; Type-referencing ops — resolve the type arg
        ((bitsize bytesize first last)
         (let ((result (eval-const expr env)))
           (if (number? result) `(int-lit ,result) expr)))

        ((val rep abstract decode)
         ;; Keep structure, resolve sub-expressions
         (map (lambda (x) (resolve-expr x env)) expr))

        ;; CHP statements — recurse
        ((var-decl)
         `(var-decl ,(cadr expr) ,(resolve-type (caddr expr) env)))

        ((var-decl-init)
         `(var-decl-init ,(cadr expr)
                         ,(resolve-type (caddr expr) env)
                         ,(resolve-expr (cadddr expr) env)))

        ((ghost-var-decl)
         `(ghost-var-decl ,(cadr expr) ,(resolve-type (caddr expr) env)))

        ((ghost-var-decl-init)
         `(ghost-var-decl-init ,(cadr expr)
                               ,(resolve-type (caddr expr) env)
                               ,(resolve-expr (cadddr expr) env)))

        ((assign ghost-assign)
         `(,tag ,(resolve-expr (cadr expr) env)
                ,(resolve-expr (caddr expr) env)))

        ((send)
         `(send ,(resolve-expr (cadr expr) env)
                ,(resolve-expr (caddr expr) env)))

        ((recv)
         `(recv ,(resolve-expr (cadr expr) env)
                ,(resolve-expr (caddr expr) env)))

        ((skip) expr)

        ((assert)
         `(assert ,(resolve-expr (cadr expr) env)))

        ((print)
         `(print ,(resolve-expr (cadr expr) env)))

        ((seq)
         `(seq ,@(map (lambda (s) (resolve-expr s env)) (cdr expr))))

        ((par)
         `(par ,@(map (lambda (s) (resolve-expr s env)) (cdr expr))))

        ((sel)
         `(sel ,@(map (lambda (g)
                        `(guard ,(resolve-expr (cadr g) env)
                                ,@(map (lambda (s) (resolve-expr s env))
                                       (cddr g))))
                      (cdr expr))))

        ((loop)
         `(loop ,@(map (lambda (s) (resolve-expr s env)) (cdr expr))))

        ;; Elab-loop: unroll
        ((elab-loop)
         (let* ((var-name (cadr expr))
                (range-expr (caddr expr))
                (body-exprs (cdddr expr))
                (lo (eval-const (cadr range-expr) env))
                (hi (eval-const (caddr range-expr) env)))
           (if (and (number? lo) (number? hi))
               `(seq ,@(let iter ((i lo) (acc '()))
                         (if (> i hi) (reverse acc)
                             (let ((loop-env (make-env env)))
                               (env-bind! loop-env var-name i)
                               (iter (+ i 1)
                                     (append (reverse
                                              (map (lambda (s)
                                                     (resolve-expr s loop-env))
                                                   body-exprs))
                                             acc))))))
               expr)))

        ;; Elab-par-loop: unroll to parallel
        ((elab-par-loop)
         (let* ((var-name (cadr expr))
                (range-expr (caddr expr))
                (body-exprs (cdddr expr))
                (lo (eval-const (cadr range-expr) env))
                (hi (eval-const (caddr range-expr) env)))
           (if (and (number? lo) (number? hi))
               `(par ,@(let iter ((i lo) (acc '()))
                         (if (> i hi) (reverse acc)
                             (let ((loop-env (make-env env)))
                               (env-bind! loop-env var-name i)
                               (iter (+ i 1)
                                     (append (reverse
                                              (map (lambda (s)
                                                     (resolve-expr s loop-env))
                                                   body-exprs))
                                             acc))))))
               expr)))

        ;; Binary ops — recurse on children, try constant folding
        ((add sub mul div mod exp eq ne lt gt le ge
          and or xor lshift rshift)
         (let ((a (resolve-expr (cadr expr) env))
               (b (resolve-expr (caddr expr) env)))
           ;; Try to fold if both are int-lit
           (let ((av (if (and (pair? a) (eq? (car a) 'int-lit)) (cadr a) #f))
                 (bv (if (and (pair? b) (eq? (car b) 'int-lit)) (cadr b) #f)))
             (if (and av bv)
                 (let ((result (eval-const `(,tag ,av ,bv) env)))
                   (cond ((number? result) `(int-lit ,result))
                         ((boolean? result) `(bool-lit ,result))
                         (else `(,tag ,a ,b))))
                 `(,tag ,a ,b)))))

        ;; Unary ops — recurse, try fold
        ((neg not pos)
         (let ((a (resolve-expr (cadr expr) env)))
           (let ((av (if (and (pair? a) (eq? (car a) 'int-lit)) (cadr a) #f)))
             (if av
                 (let ((result (eval-const `(,tag ,av) env)))
                   (cond ((number? result) `(int-lit ,result))
                         ((boolean? result) `(bool-lit ,result))
                         (else `(,tag ,a))))
                 `(,tag ,a)))))

        ;; Access ops
        ((field-access)
         `(field-access ,(resolve-expr (cadr expr) env) ,(caddr expr)))

        ((array-access)
         `(array-access ,(resolve-expr (cadr expr) env)
                        ,(resolve-expr (caddr expr) env)))

        ((bit-range)
         `(bit-range ,(resolve-expr (cadr expr) env)
                     ,(resolve-expr (caddr expr) env)
                     ,(resolve-expr (cadddr expr) env)))

        ((probe)
         `(probe ,(resolve-expr (cadr expr) env)))

        ((call)
         `(call ,(cadr expr)
                ,@(map (lambda (a) (resolve-expr a env)) (cddr expr))))

        ((call-qualified)
         `(call-qualified ,(cadr expr) ,(caddr expr)
                          ,@(map (lambda (a) (resolve-expr a env))
                                 (cdddr expr))))

        ((succ pred ord)
         `(,tag ,(resolve-expr (cadr expr) env)))

        ((anon-array)
         `(anon-array ,@(map (lambda (a) (resolve-expr a env)) (cdr expr))))

        ;; Reduce loops
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         (let* ((var-name (cadr expr))
                (range-expr (caddr expr))
                (body-expr (cadddr expr))
                (lo (eval-const (cadr range-expr) env))
                (hi (eval-const (caddr range-expr) env))
                (op (case tag
                      ((reduce-add) 'add)
                      ((reduce-mul) 'mul)
                      ((reduce-and) 'and)
                      ((reduce-or) 'or)
                      ((reduce-xor) 'xor))))
           (if (and (number? lo) (number? hi))
               (let iter ((i lo) (acc #f))
                 (if (> i hi) (if acc acc
                                  ;; Identity elements for empty ranges
                                  (case tag
                                    ((reduce-add) `(int-lit 0))
                                    ((reduce-mul) `(int-lit 1))
                                    ((reduce-and) `(int-lit -1))  ;; all-ones
                                    ((reduce-or)  `(int-lit 0))
                                    ((reduce-xor) `(int-lit 0))
                                    (else `(int-lit 0))))
                     (let ((loop-env (make-env env)))
                       (env-bind! loop-env var-name i)
                       (let ((val (resolve-expr body-expr loop-env)))
                         (iter (+ i 1)
                               (if acc `(,op ,acc ,val) val))))))
               expr)))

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

;; Resolve an instance type, handling generic interface references
;; type-expr: e.g. (qualified-type "Buf" "T")
;; actuals: evaluated generic parameters, e.g. (8)
;; Returns a concrete process-type or the original expression
(define (resolve-instance-type type-expr actuals env)
  (if (and (pair? type-expr) (eq? (car type-expr) 'qualified-type))
      (let* ((intf-name (cadr type-expr))
             (type-name (caddr type-expr))
             (looked-up (env-lookup env intf-name)))
        (cond
         ;; Already an interface-record — look up the type directly
         ((and looked-up (interface-record? looked-up))
          (let ((td (interface-record-lookup looked-up type-name)))
            (if (and td (pair? td)
                     (memq (car td) '(type-opaque type-def type-branded)))
                (resolve-type (caddr td) env)
                type-expr)))
         ;; Generic-interface — instantiate with actuals
         ((and looked-up (pair? looked-up)
               (eq? (car looked-up) 'generic-interface))
          (instantiate-generic-type looked-up type-name actuals env))
         (else
          ;; Try the prefixed key
          (let ((gi (env-lookup env (string-append "generic-interface:" intf-name))))
            (if (and gi (pair? gi) (eq? (car gi) 'generic-interface))
                (instantiate-generic-type gi type-name actuals env)
                (resolve-type type-expr env))))))
      (resolve-type type-expr env)))

;; Instantiate a generic interface's type with given actuals
(define (instantiate-generic-type generic type-name actuals env)
  (let* ((params-clause (caddr generic))
         (formals (if (and (pair? params-clause) (eq? (car params-clause) 'params))
                      (cdr params-clause) '()))
         (subst-env (make-env env)))
    ;; Bind formals to actuals
    (let bind-loop ((fs formals) (as actuals))
      (if (and (pair? fs) (pair? as))
          (begin
            (env-bind! subst-env (cadr (car fs)) (car as))
            (bind-loop (cdr fs) (cdr as)))))
    ;; Find the type in the generic body and resolve it
    (let body-loop ((items (cdddr generic)))
      (cond
       ((null? items) type-expr)
       ((and (pair? (car items))
             (memq (car (car items)) '(type-opaque type-def type-branded))
             (equal? (cadr (car items)) type-name))
        (resolve-type (caddr (car items)) subst-env))
       (else (body-loop (cdr items)))))))

(define (expand-subcells subcells-body env global-env)
  ;; subcells-body is the list of statements inside (subcells ...)
  ;; Returns: list of expanded subcell items
  (let loop ((items subcells-body) (acc '()))
    (if (null? items) (reverse acc)
        (let ((item (car items)))
          (if (not (pair? item))
              (loop (cdr items) acc)
              (case (car item)
                ((chan-decl)
                 ;; (chan-decl "name" type-expr)
                 (let ((resolved `(chan-decl ,(cadr item)
                                            ,(resolve-type (caddr item) env))))
                   (loop (cdr items) (cons resolved acc))))

                ((instance)
                 ;; (instance "name" proc-type-expr (actuals ...) (bindings ...))
                 (let* ((inst-name (cadr item))
                        (proc-type-expr (caddr item))
                        (actuals-clause (cadddr item))
                        (bindings-clause (car (cddddr item)))
                        ;; Resolve actuals
                        (resolved-actuals
                         (map (lambda (a) (eval-const a env))
                              (cdr actuals-clause)))
                        ;; Resolve bindings
                        (resolved-bindings
                         (map (lambda (b) (resolve-expr b env))
                              (cdr bindings-clause)))
                        ;; Resolve the process type (may be qualified/generic)
                        (resolved-proc-type
                         (resolve-instance-type proc-type-expr
                                                resolved-actuals env)))
                   (loop (cdr items)
                         (cons `(instance ,inst-name
                                         ,resolved-proc-type
                                         (actuals ,@resolved-actuals)
                                         (bindings ,@resolved-bindings)
                                         (source-type ,proc-type-expr))
                               acc))))

                ((elab-loop)
                 ;; (elab-loop "i" range-expr stmt ...)
                 (let* ((var-name (cadr item))
                        (range-expr (caddr item))
                        (body-stmts (cdddr item))
                        (lo (eval-const (cadr range-expr) env))
                        (hi (eval-const (caddr range-expr) env)))
                   (if (and (number? lo) (number? hi))
                       (let iter ((i lo) (inner-acc acc))
                         (if (> i hi)
                             (loop (cdr items) inner-acc)
                             (let ((loop-env (make-env env)))
                               (env-bind! loop-env var-name i)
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
                 (loop (cdr items) (cons item acc)))))))))

;; cddddr helper
(define (cddddr x) (cdr (cdddr x)))


;; ===================================================================
;; Process body resolver
;; ===================================================================

(define (resolve-process-body body env)
  ;; body is a list of blocks: (chp ...), (subcells ...), (prs ...), (env ...)
  (map (lambda (block)
         (if (not (pair? block)) block
             (case (car block)
               ((chp)
                `(chp ,@(map (lambda (s) (resolve-expr s env)) (cdr block))))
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


;; ===================================================================
;; Import resolution helper
;; ===================================================================

;; Try to resolve an import name: if not in env, try file resolution
(define (resolve-import-name! name global-env)
  (if (not (env-lookup global-env name))
      (resolve-file-import! name global-env)))

;; ===================================================================
;; Main elaboration pipeline
;; ===================================================================

;; (elaborate file-sexp)
;;
;; Takes a (cast3-file decl ...) and returns a (flat-design process ...)
;; with all generics resolved, types concrete, subcells expanded.

(define (elaborate file-sexp)
  (if (not (and (pair? file-sexp) (eq? (car file-sexp) 'cast3-file)))
      (error "elaborate: expected (cast3-file ...)"))

  (set! *elab-errors* '())

  (let ((global-env (make-env #f))
        (decls (cdr file-sexp))
        (processes '()))

    ;; === Pass 1: Register all top-level declarations ===
    (for-each
     (lambda (decl)
       (if (pair? decl)
           (case (car decl)
             ((interface)
              ;; (interface "Name" import ... decl ...)
              (let ((ir (build-interface-record decl global-env)))
                (env-bind! global-env (cadr decl) ir)
                (env-import! global-env ir)))

             ((generic-interface)
              ;; Register the generic interface template
              ;; Use a prefixed key so it doesn't collide with generic-module
              (env-bind! global-env (string-append "generic-interface:" (cadr decl)) decl)
              ;; Also register under the bare name (may be overwritten by module)
              (env-bind! global-env (cadr decl) decl))

             ((generic-module)
              ;; Register the generic module template under a prefixed key
              (env-bind! global-env (string-append "generic-module:" (cadr decl)) decl)
              ;; Also register under bare name
              (env-bind! global-env (cadr decl) decl))

             ((interface-inst)
              ;; Defer — handled in pass 2
              #f)

             ((module module-extends)
              ;; Defer — handled in pass 3
              #f)

             (else #f))))
     decls)

    ;; === Pass 2: Instantiate generics ===
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (car decl) 'interface-inst))
           (let* ((inst-name (cadr decl))
                  (gen-name (caddr decl))
                  (actuals-clause (cadddr decl))
                  (raw-actuals (cdr actuals-clause))
                  ;; Prefer generic-interface over generic-module for interface-inst
                  (generic (or (env-lookup global-env
                                           (string-append "generic-interface:" gen-name))
                               (env-lookup global-env gen-name))))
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
               ;; Bind each formal to its actual value
               (for-each
                (lambda (formal actual)
                  (let ((kind (car formal))
                        (name (cadr formal)))
                    (case kind
                      ((param-interface)
                       ;; Interface params: import so qualified access works
                       (if (interface-record? actual)
                           (env-import! subst-env actual name)
                           ;; If it's not yet an ir, try to look it up
                           (let ((ir (if (and (pair? actual)
                                              (eq? (car actual) 'interface-record))
                                         actual
                                         (env-lookup global-env
                                                     (if (string? actual) actual
                                                         (if (and (pair? actual)
                                                                  (eq? (car actual) 'ident))
                                                             (cadr actual) ""))))))
                             (if (and ir (interface-record? ir))
                                 (env-import! subst-env ir name)
                                 (env-bind! subst-env name actual)))))
                      (else
                       (env-bind! subst-env name actual)))))
                formals evaled-actuals)
               ;; Build the instantiated interface
               (let* ((body (cdddr generic))
                      (resolved-body (resolve-generic-body body subst-env))
                      (inst-sexp `(interface ,inst-name ,@resolved-body))
                      (ir (build-interface-record inst-sexp global-env)))
                 ;; Register in global env
                 (env-bind! global-env inst-name ir)
                 (env-import! global-env ir))))))
     decls)

    ;; === Pass 3: Process modules ===
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (car decl) 'module))
           (let* ((mod-name (cadr decl))
                  (mod-env (make-env global-env)))
             ;; Process imports
             (for-each
              (lambda (item)
                (if (pair? item)
                    (case (car item)
                      ((import)
                       (let ((name (cadr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (env-lookup global-env name)))
                           (if ir (env-import! mod-env ir)
                               (elab-error
                                (string-append
                                 "import " name ": not found in search path ("
                                 (interface-name->filename name) " searched in: "
                                 (apply string-append
                                        (map (lambda (d) (string-append d " "))
                                             *elab-search-path*))
                                 ")"))))))
                      ((import-as)
                       (let ((name (cadr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (env-lookup global-env name)))
                           (if ir (env-import! mod-env ir (caddr item))
                               (elab-error
                                (string-append
                                 "import " name " as " (caddr item)
                                 ": not found in search path"))))))
                      ((from-import)
                       (let ((name (cadr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (env-lookup global-env name)))
                           (if ir (env-from-import! mod-env ir (caddr item))
                               (elab-error
                                (string-append
                                 "from " name " import: not found in search path"))))))
                      ((from-import-as)
                       (let ((name (cadr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (env-lookup global-env name)))
                           (if ir (env-from-import! mod-env ir
                                                    (caddr item) (cadddr item))))))
                      (else #f))))
              (cddr decl))

             ;; Make exported interface names visible unqualified
             (let ((exports-clause (find-exports decl)))
               (if exports-clause
                   (for-each
                    (lambda (intf-name)
                      (let ((ir (env-lookup global-env intf-name)))
                        (if (and ir (interface-record? ir))
                            ;; Bind each name from the interface into mod-env
                            (for-each
                             (lambda (binding)
                               (env-bind! mod-env (car binding) (cdr binding)))
                             (interface-record-bindings ir)))))
                    (cdr exports-clause))))

             ;; Process reveals and other body items
             (for-each
              (lambda (item)
                (if (pair? item)
                    (case (car item)
                      ((reveal)
                       ;; (reveal "T" (process block ...))
                       (let* ((type-name (cadr item))
                              (body (caddr item)))
                         (if (and (pair? body) (eq? (car body) 'process))
                             (let* ((blocks (cdr body))
                                    (resolved-blocks
                                     (resolve-process-body blocks mod-env))
                                    ;; Get the interface's type declaration
                                    ;; for port info
                                    (port-info (get-port-info mod-name type-name
                                                              global-env decl)))
                               (set! processes
                                     (cons `(process ,mod-name ,type-name
                                                     ,port-info
                                                     ,@resolved-blocks)
                                           processes))))))

                      ((const-def)
                       (let ((val (eval-const (caddr item) mod-env)))
                         (env-bind! mod-env (cadr item)
                                    `(const-def ,(cadr item) ,val))))

                      ((type-def)
                       (env-bind! mod-env (cadr item) item))

                      (else #f))))
              (cddr decl)))))
     decls)

    ;; === Pass 4: Process extends ===
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (car decl) 'module-extends))
           (let* ((ext-name (cadr decl))
                  (parent-name (caddr decl))
                  (replacements (cdddr decl))
                  ;; Find the parent module's process in our list
                  (parent-proc (find-process-by-module parent-name
                                                       (reverse processes))))
             (if (not parent-proc)
                 (elab-error (string-append
                  "extends: parent module not found: " parent-name))
                 ;; Copy parent subcells, apply replacements
                 (let* ((parent-blocks (cddddr parent-proc))
                        (new-blocks (apply-replacements parent-blocks
                                                        replacements
                                                        global-env))
                        ;; Get port info from parent
                        (parent-ports (cadddr parent-proc)))
                   (set! processes
                         (cons `(process ,ext-name "T"
                                        ,parent-ports
                                        ,@new-blocks)
                               processes)))))))
     decls)

    ;; === Pass 5: Type checking on elaborated processes ===
    ;; (branded types, subtype checks, range overflow)
    (for-each
     (lambda (proc)
       (if (and (pair? proc) (eq? (car proc) 'process))
           (type-check-process! proc global-env)))
     (reverse processes))

    ;; === Pass 6: Semantic checks on raw file-sexp ===
    ;; (dup ident, encoding, import cycle, generic kind, undeclared,
    ;;  const purity, bad reveal, missing exports, replace ports,
    ;;  subcell wiring)
    (check-file-semantics! file-sexp global-env)

    ;; Build output — fail if errors found
    (if (pair? *elab-errors*)
        (error (string-append "Elaboration failed with "
                              (number->string (length *elab-errors*))
                              " error(s)"))
        `(flat-design ,@(reverse processes)))))


;; ===================================================================
;; Error reporting
;; ===================================================================

(define *elab-errors* '())

(define (elab-error msg)
  (set! *elab-errors* (cons msg *elab-errors*))
  (display (string-append "ERROR: " msg NL-elab)))

(define (elab-warning msg)
  (display (string-append "WARNING: " msg NL-elab)))


;; ===================================================================
;; Extends/replace
;; ===================================================================

;; Find a process in the process list by module name
(define (find-process-by-module name procs)
  (cond
   ((null? procs) #f)
   ((and (pair? (car procs))
         (eq? (car (car procs)) 'process)
         (equal? (cadr (car procs)) name))
    (car procs))
   (else (find-process-by-module name (cdr procs)))))

;; Apply replacements to the process blocks from a parent.
;; replacements: list of (replace "inst-name" new-type-expr)
(define (apply-replacements parent-blocks replacements global-env)
  (map (lambda (block)
         (if (and (pair? block) (eq? (car block) 'subcells))
             ;; Replace instances in subcells block
             `(subcells ,@(map (lambda (item)
                                 (apply-one-replacement item replacements global-env))
                               (cdr block)))
             block))
       parent-blocks))

;; Apply a replacement to a single subcell item
(define (apply-one-replacement item replacements global-env)
  (if (and (pair? item) (eq? (car item) 'instance))
      (let* ((inst-name (cadr item))
             (repl (find-replacement inst-name replacements)))
        (if repl
            ;; Replace the process type, keep bindings.
            ;; Inherit original instance's actuals for generic resolution.
            (let* ((orig-actuals-clause (cadddr item))
                   (orig-actuals (if (and (pair? orig-actuals-clause)
                                          (eq? (car orig-actuals-clause) 'actuals))
                                     (map (lambda (a) (eval-const a global-env))
                                          (cdr orig-actuals-clause))
                                     '()))
                   (new-type (resolve-instance-type (caddr repl)
                                                    orig-actuals global-env)))
              `(instance ,inst-name ,new-type
                         ,orig-actuals-clause
                         ,(car (cddddr item))))  ;; bindings
            item))
      item))

;; Find a replacement for a given instance name
(define (find-replacement inst-name replacements)
  (cond
   ((null? replacements) #f)
   ((and (pair? (car replacements))
         (eq? (car (car replacements)) 'replace)
         (equal? (cadr (car replacements)) inst-name))
    (car replacements))
   (else (find-replacement inst-name (cdr replacements)))))


;; ===================================================================
;; Type checking (Pass 5)
;; ===================================================================

;; Check a single process for type errors
(define (type-check-process! proc global-env)
  (let* ((mod-name (cadr proc))
         (ports-clause (cadddr proc))
         (blocks (cddddr proc)))
    ;; Build a type environment from port declarations
    (let ((type-env (make-env global-env)))
      ;; Make exported interface names visible (for type resolution)
      ;; Look up the interface with the same name as the module
      (let ((ir (env-lookup global-env mod-name)))
        (if (and ir (interface-record? ir))
            (for-each
             (lambda (binding)
               (env-bind! type-env (car binding) (cdr binding)))
             (interface-record-bindings ir))))
      ;; Register port types — resolve through type-env to preserve branded
      (if (and (pair? ports-clause) (eq? (car ports-clause) 'ports))
          (for-each
           (lambda (p)
             (if (and (pair? p) (eq? (car p) 'port))
                 (let ((resolved (resolve-type-fully (cadddr p) type-env)))
                   (env-bind! type-env (cadr p) resolved))))
           (cdr ports-clause)))
      ;; Check each block
      (for-each
       (lambda (block)
         (if (pair? block)
             (case (car block)
               ((chp) (type-check-chp! (cdr block) type-env mod-name))
               ((subcells) (type-check-subcells! (cdr block) type-env
                                                  mod-name global-env))
               (else #f))))
       blocks))))

;; Type-check CHP statements
(define (type-check-chp! stmts type-env mod-name)
  (for-each
   (lambda (stmt)
     (if (pair? stmt)
         (case (car stmt)
           ;; var-decl: register resolved type (preserves branded)
           ((var-decl)
            (env-bind! type-env (cadr stmt)
                       (resolve-type-fully (caddr stmt) type-env)))
           ;; var-decl-init: register type + check init value
           ((var-decl-init)
            (let* ((var-name (cadr stmt))
                   (var-type (resolve-type-fully (caddr stmt) type-env))
                   (init-val (cadddr stmt)))
              (env-bind! type-env var-name var-type)
              ;; Check range for nat-type with literal init
              (check-range-init! var-name var-type init-val mod-name)))
           ;; assign: check LHS type vs RHS type (bits/nat, enum cross-assign)
           ((assign)
            (let* ((lhs-expr (cadr stmt))
                   (rhs-expr (caddr stmt))
                   (lhs-name (expr->simple-name lhs-expr))
                   (rhs-name (expr->simple-name rhs-expr)))
              (if (and lhs-name rhs-name)
                  (let ((lhs-type (env-lookup type-env lhs-name))
                        (rhs-type (env-lookup type-env rhs-name)))
                    (if (and lhs-type rhs-type)
                        (let ((lt (resolve-type-fully lhs-type type-env))
                              (rt (resolve-type-fully rhs-type type-env)))
                          (check-assign-type! lhs-name lt
                                              rhs-name rt mod-name)))))))
           ;; send: check channel type vs value type
           ((send)
            (let* ((chan-expr (cadr stmt))
                   (val-expr (caddr stmt))
                   (chan-name (expr->simple-name chan-expr))
                   (val-name (expr->simple-name val-expr)))
              (if (and chan-name val-name)
                  (let ((chan-type (env-lookup type-env chan-name))
                        (val-type (env-lookup type-env val-name)))
                    (if (and chan-type val-type)
                        ;; Resolve named types to concrete before checking
                        (let ((ct (resolve-type-fully chan-type type-env))
                              (vt (resolve-type-fully val-type type-env)))
                          (check-send-type! chan-name ct
                                            val-name vt mod-name)))))))
           ;; recv: register the received var's type from the channel
           ((recv) #f)  ;; type flows from channel to var
           ;; seq: recurse
           ((seq) (type-check-chp! (cdr stmt) type-env mod-name))
           ;; loop: recurse
           ((loop) (type-check-chp! (cdr stmt) type-env mod-name))
           ;; sel: recurse into guard bodies AND check guard expressions
           ((sel)
            (for-each
             (lambda (g)
               (if (and (pair? g) (eq? (car g) 'guard))
                   (begin
                     ;; Check the guard expression for type errors
                     (check-guard-expr! (cadr g) type-env mod-name)
                     ;; Recurse into guard body
                     (type-check-chp! (cddr g) type-env mod-name))))
             (cdr stmt)))
           (else #f))))
   stmts))

;; Resolve a type fully: follow named-type references to concrete types
(define (resolve-type-fully ty env)
  (cond
   ((not (pair? ty)) ty)
   ((named-type? ty)
    (let ((v (env-lookup env (named-type-name ty))))
      (cond
       ((not v) ty)
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ;; type-branded: return the declaration itself (identity-based)
       ((and (pair? v) (eq? (car v) 'type-branded)) v)
       ((concrete-type? v) v)
       (else ty))))
   ((qualified-type? ty)
    (let ((v (env-lookup-qualified env
               (qualified-type-intf ty) (qualified-type-name ty))))
      (cond
       ((not v) ty)
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ((and (pair? v) (eq? (car v) 'type-branded)) v)
       ((concrete-type? v) v)
       (else ty))))
   (else ty)))

;; Check that a send's value type matches the channel/port type
(define (check-send-type! chan-name chan-type val-name val-type mod-name)
  (if (not (and (pair? chan-type) (pair? val-type)))
      #f
      (let* ((ct chan-type)
             (vt val-type)
             (ct-branded (or (branded-type? ct)
                             (and (pair? ct) (eq? (car ct) 'type-branded))))
             (vt-branded (or (branded-type? vt)
                             (and (pair? vt) (eq? (car vt) 'type-branded)))))
        (cond
         ((or ct-branded vt-branded)
          (if (not (eq? ct vt))
              (elab-error (string-append
               "Type error: cannot send value of type '" val-name
               "' on port '" chan-name
               "'. Types are distinct branded types."))))
         ((and (concrete-type? ct) (concrete-type? vt))
          (if (not (subtype? vt ct))
              (elab-error (string-append
               "Type error: value type "
               (type->string vt)
               " is not a subtype of port type "
               (type->string ct)
               " in module " mod-name))))))))

;; Check range for var-decl-init
(define (check-range-init! var-name var-type init-val mod-name)
  (if (and (pair? var-type)
           (or (eq? (car var-type) 'nat-type)
               (eq? (car var-type) 'int-type))
           (pair? init-val)
           (eq? (car init-val) 'int-lit))
      (let ((lo (cadr var-type))
            (hi (caddr var-type))
            (v (cadr init-val)))
        (if (and (number? lo) (number? hi) (number? v))
            (if (or (< v lo) (> v hi))
                (elab-error (string-append
                 "Range error: initial value " (number->string v)
                 " is outside the range ["
                 (number->string lo) ".." (number->string hi)
                 "] for type " (type->string var-type) ".")))))))

;; Check assignment type compatibility (bits/nat cross-family, enum cross-type)
(define (check-assign-type! lhs-name lhs-type rhs-name rhs-type mod-name)
  (if (not (and (pair? lhs-type) (pair? rhs-type)))
      #f
      (let ((lt lhs-type) (rt rhs-type))
        (cond
         ;; Branded types: must be identical object
         ((or (branded-type? lt) (branded-type? rt)
              (and (pair? lt) (eq? (car lt) 'type-branded))
              (and (pair? rt) (eq? (car rt) 'type-branded)))
          (if (not (eq? lt rt))
              (elab-error (string-append
               "Type error: cannot assign value of type '" rhs-name
               "' to variable '" lhs-name
               "'. Types are distinct branded types."))))
         ;; bits/nat cross-family: bits is ring arithmetic, nat is bounded
         ((and (bits-type? rt) (or (nat-type? lt) (nat-unbounded? lt)))
          (elab-error (string-append
           "Type error: cannot assign value of type "
           (type->string rt) " to variable '" lhs-name
           "' of type " (type->string lt)
           ". The bits and nat type families are not interchangeable.")))
         ((and (or (nat-type? rt) (nat-unbounded? rt)) (bits-type? lt))
          (elab-error (string-append
           "Type error: cannot assign value of type "
           (type->string rt) " to variable '" lhs-name
           "' of type " (type->string lt)
           ". The bits and nat type families are not interchangeable.")))
         ;; Enum cross-type: distinct enum types with shared member names
         ((and (enum-type? lt) (enum-type? rt))
          (if (not (type-equal? lt rt))
              (elab-error (string-append
               "Type error: cannot assign value of type '"
               rhs-name "' to variable '" lhs-name
               "'. Distinct enumeration types are not interchangeable"
               " even when they share member names."))))
         ;; General subtype check
         ((and (concrete-type? lt) (concrete-type? rt))
          (if (not (subtype? rt lt))
              (elab-error (string-append
               "Type error: value type "
               (type->string rt)
               " is not assignable to variable '" lhs-name
               "' of type " (type->string lt)
               " in module " mod-name))))))))

;; Check guard expression for type errors (enum/type mismatches in comparisons)
(define (check-guard-expr! expr type-env mod-name)
  (if (not (pair? expr)) #f
      (let ((tag (car expr)))
        (case tag
          ;; eq/neq: check both sides have compatible types
          ((eq neq lt gt le ge)
           (let* ((lhs (cadr expr))
                  (rhs (caddr expr))
                  (lhs-name (expr->simple-name lhs))
                  (rhs-name (expr->simple-name rhs)))
             (if (and lhs-name rhs-name)
                 (let ((lt-type (resolve-type-fully
                                 (or (env-lookup type-env lhs-name) '()) type-env))
                       (rt-type (resolve-type-fully
                                 (or (env-lookup type-env rhs-name) '()) type-env)))
                   (if (and (pair? lt-type) (pair? rt-type))
                       (cond
                        ;; Enum cross-type comparison
                        ((and (enum-type? lt-type) (enum-type? rt-type))
                         (if (not (type-equal? lt-type rt-type))
                             (elab-error (string-append
                              "Type error: cannot compare value of type '"
                              lhs-name "' with value of type '"
                              rhs-name "'. Distinct enumeration types are not"
                              " interchangeable even when they share member names."))))
                        ;; bits/nat cross-family comparison
                        ((or (and (bits-type? lt-type)
                                  (or (nat-type? rt-type) (nat-unbounded? rt-type)))
                             (and (or (nat-type? lt-type) (nat-unbounded? lt-type))
                                  (bits-type? rt-type)))
                         (elab-error (string-append
                          "Type error: cannot compare " (type->string lt-type)
                          " with " (type->string rt-type)
                          " in guard. The bits and nat type families are not"
                          " interchangeable.")))
                        (else #f)))))))
          ;; Boolean connectives: recurse
          ((and or) (check-guard-expr! (cadr expr) type-env mod-name)
                    (check-guard-expr! (caddr expr) type-env mod-name))
          ((not)    (check-guard-expr! (cadr expr) type-env mod-name))
          (else #f)))))

;; Type-check subcells: verify channel types match at connection points
;; AND check direction compatibility (no two outputs on same channel)
(define (type-check-subcells! items type-env mod-name global-env)
  ;; First pass: register channel types
  (for-each
   (lambda (item)
     (if (and (pair? item) (eq? (car item) 'chan-decl))
         (let ((chan-name (cadr item))
               (chan-type (caddr item)))
           ;; channel-type wraps data type: (channel-type (bits-type 8))
           (if (and (pair? chan-type) (eq? (car chan-type) 'channel-type))
               (env-bind! type-env chan-name (cadr chan-type))
               (env-bind! type-env chan-name chan-type)))))
   items)

  ;; Second pass: check instance port bindings against channel types
  ;; AND track direction usage per channel
  ;; chan-dirs: ((chan-name . ((dir inst-name proc-desc) ...)) ...)
  (let ((chan-dirs '()))

    (for-each
     (lambda (item)
       (if (and (pair? item) (eq? (car item) 'instance))
           (let* ((inst-name (cadr item))
                  (proc-type (caddr item))
                  (bindings-clause (car (cddddr item)))
                  (bindings (cdr bindings-clause))
                  (ports (if (process-type? proc-type)
                             (process-ports proc-type) '()))
                  (proc-desc (type->string proc-type)))
             ;; Match each binding to its port
             (let check-loop ((ps ports) (bs bindings))
               (if (and (pair? ps) (pair? bs))
                   (let* ((port (car ps))
                          (binding (car bs))
                          (bind-name (expr->simple-name binding)))
                     (if (and bind-name
                              (and (pair? port) (eq? (car port) 'port)))
                         (let ((chan-type (env-lookup type-env bind-name))
                               (pt (resolve-type-fully (port-type port) type-env))
                               (dir (port-dir port)))
                           ;; Type check
                           (if (and chan-type (pair? chan-type)
                                    (pair? pt)
                                    (concrete-type? chan-type)
                                    (concrete-type? pt)
                                    (not (type-equal? chan-type pt))
                                    (not (subtype? chan-type pt))
                                    (not (subtype? pt chan-type)))
                               (elab-error (string-append
                                "Type error: channel '" bind-name "' carries "
                                (type->string chan-type)
                                " but port '" (port-name port)
                                "' of instance '" inst-name
                                "' expects " (type->string pt) ".")))
                           ;; Track direction
                           (let ((existing (assoc bind-name chan-dirs)))
                             (if existing
                                 (set-cdr! existing
                                           (cons (list dir inst-name proc-desc)
                                                 (cdr existing)))
                                 (set! chan-dirs
                                       (cons (cons bind-name
                                                   (list (list dir inst-name proc-desc)))
                                             chan-dirs))))))
                     (check-loop (cdr ps) (cdr bs))))))))
     items)

    ;; Third pass: check direction conflicts
    (for-each
     (lambda (entry)
       (let* ((chan-name (car entry))
              (usages (cdr entry))
              (outputs (filter (lambda (u) (eq? (car u) '+)) usages))
              (inputs  (filter (lambda (u) (eq? (car u) '-)) usages)))
         ;; More than one output on the same channel
         (if (> (length outputs) 1)
             (elab-error (string-append
              "Direction error: channel '" chan-name
              "' is connected to output port of '" (cadr (car outputs))
              "' (" (caddr (car outputs)) ")"
              " and output port of '" (cadr (cadr outputs))
              "' (" (caddr (cadr outputs)) ")"
              ". A channel must have exactly one sender and one receiver.")))
         ;; More than one input on the same channel
         (if (> (length inputs) 1)
             (elab-error (string-append
              "Direction error: channel '" chan-name
              "' is connected to input port of '" (cadr (car inputs))
              "' (" (caddr (car inputs)) ")"
              " and input port of '" (cadr (cadr inputs))
              "' (" (caddr (cadr inputs)) ")"
              ". A channel must have exactly one sender and one receiver.")))))
     chan-dirs)))

;; Extract a simple name from an expression (ident only)
(define (expr->simple-name expr)
  (if (and (pair? expr) (eq? (car expr) 'ident))
      (cadr expr)
      #f))


;; ===================================================================
;; Pass 6: Semantic checks on raw file-sexp
;; ===================================================================
;;
;; These checks catch errors that operate on the parse tree rather than
;; the elaborated process graph: duplicate identifiers, import cycles,
;; encoding injectivity, generic parameter kinds, const purity, reveal
;; port coverage, missing exports, undeclared identifiers, and extends
;; replacement port compatibility.

(define (check-file-semantics! file-sexp global-env)
  (let ((decls (if (pair? file-sexp) (cdr file-sexp) '())))

    ;; 1. Import cycle detection
    (check-import-cycles! decls)

    ;; 2. Per-declaration checks
    (for-each
     (lambda (decl)
       (if (pair? decl)
           (case (car decl)
             ((interface)
              (check-interface-semantics! decl global-env))
             ((generic-interface)
              (check-interface-semantics! decl global-env))
             ((interface-inst)
              (check-generic-kind! decl global-env))
             ((module)
              (check-module-semantics! decl file-sexp global-env))
             ((module-extends)
              (check-extends-semantics! decl file-sexp global-env))
             (else #f))))
     decls)))

;; ---------------------------------------------------------------
;; Import cycle detection
;; ---------------------------------------------------------------

(define (check-import-cycles! decls)
  (let ((import-map '()))
    ;; Build adjacency: intf-name -> list of imported names
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (memq (car decl) '(interface generic-interface)))
           (let ((name (cadr decl))
                 (imports '()))
             (for-each
              (lambda (item)
                (if (and (pair? item)
                         (memq (car item) '(import import-as from-import from-import-as)))
                    (set! imports (cons (cadr item) imports))))
              (cddr decl))
             (set! import-map (cons (cons name imports) import-map)))))
     decls)
    ;; Check for pairwise cycles: A imports B and B imports A
    (let ((reported '()))
      (for-each
       (lambda (entry)
         (let ((name (car entry)))
           (for-each
            (lambda (imp)
              (let ((imp-entry (assoc imp import-map)))
                (if (and imp-entry
                         (member name (cdr imp-entry))
                         (not (member name reported)))
                    (begin
                      (set! reported (cons imp reported))
                      (elab-error (string-append
                       "Semantic error: circular import dependency between '"
                       name "' and '" imp "'."))))))
            (cdr entry))))
       import-map))))

;; ---------------------------------------------------------------
;; Interface semantic checks: dup_ident, bad_enum_encoding, non_pure_const
;; ---------------------------------------------------------------

(define (check-interface-semantics! intf-decl global-env)
  (let ((name (cadr intf-decl))
        (body (cddr intf-decl))
        (seen-names '()))
    (for-each
     (lambda (item)
       (if (pair? item)
           (begin
             ;; Duplicate identifier check
             (let ((item-name (case (car item)
                                ((type-def type-opaque type-branded const-def
                                  func-def func-external ghost-var
                                  assume guarantee invariant)
                                 (cadr item))
                                (else #f))))
               (if item-name
                   (begin
                     (if (member item-name seen-names)
                         (elab-error (string-append
                          "Semantic error: identifier '" item-name
                          "' already declared in interface '" name "'.")))
                     (set! seen-names (cons item-name seen-names)))))
             ;; Encoding injectivity check for represents-type
             (if (and (eq? (car item) 'type-def)
                      (pair? (caddr item))
                      (eq? (car (caddr item)) 'represents-type))
                 (let ((repr (caddr item)))
                   (if (and (pair? (caddr repr))
                            (eq? (car (caddr repr)) 'encoding-explicit))
                       (check-encoding-injective! (cadr item) (caddr repr)))))
             ;; Const purity check
             (if (eq? (car item) 'const-def)
                 (check-const-purity! (cadr item) (caddr item) body)))))
     body)))

;; Check explicit encoding for injectivity
(define (check-encoding-injective! type-name enc)
  (let ((pairs (cdr enc)))
    (let loop ((ps pairs) (vals '()))
      (if (pair? ps)
          (let ((val (if (pair? (car ps)) (cadr (car ps)) #f)))
            (if (and val (member val vals))
                (elab-error (string-append
                 "Semantic error: explicit encoding for type '"
                 type-name "' is not injective."))
                (loop (cdr ps) (if val (cons val vals) vals))))))))

;; Check const purity: flag if const calls an impure function
(define (check-const-purity! const-name expr body)
  (if (and (pair? expr) (eq? (car expr) 'call))
      (let ((func-name (cadr expr)))
        (for-each
         (lambda (item)
           (if (and (pair? item) (eq? (car item) 'func-def)
                    (equal? (cadr item) func-name))
               (if (expr-has-chan-op? item)
                   (elab-error (string-append
                    "Semantic error: function '" func-name
                    "' performs channel operations and cannot be "
                    "called at elaboration time in a const declaration.")))))
         body))))

;; Check if an expression tree contains send/recv
(define (expr-has-chan-op? expr)
  (cond
   ((not (pair? expr)) #f)
   ((memq (car expr) '(send recv)) #t)
   (else (let loop ((xs (cdr expr)))
           (cond ((null? xs) #f)
                 ((expr-has-chan-op? (car xs)) #t)
                 (else (loop (cdr xs))))))))

;; ---------------------------------------------------------------
;; Generic parameter kind checking (bad_generic_kind)
;; ---------------------------------------------------------------

(define (check-generic-kind! decl global-env)
  ;; decl is (interface-inst "Name" "Generic" (actuals ...))
  (let* ((gen-name (caddr decl))
         (actuals-clause (cadddr decl))
         (raw-actuals (cdr actuals-clause))
         (generic (or (env-lookup global-env
                                  (string-append "generic-interface:" gen-name))
                      (env-lookup global-env gen-name))))
    (if (and generic (pair? generic)
             (memq (car generic) '(generic-interface generic-module)))
        (let ((params-clause (caddr generic)))
          (if (and (pair? params-clause) (eq? (car params-clause) 'params))
              (let loop ((formals (cdr params-clause))
                         (actuals raw-actuals))
                (if (and (pair? formals) (pair? actuals))
                    (begin
                      (let ((formal (car formals))
                            (actual (car actuals)))
                        (if (and (pair? formal) (eq? (car formal) 'param-interface))
                            (let ((val (eval-const actual global-env)))
                              (if (number? val)
                                  (elab-error (string-append
                                   "Semantic error: generic parameter '"
                                   (cadr formal)
                                   "' expects an interface but received "
                                   "an integer literal."))))))
                      (loop (cdr formals) (cdr actuals))))))))))

;; ---------------------------------------------------------------
;; Module semantic checks: bad_reveal, missing_exports, undeclared
;; ---------------------------------------------------------------

(define (check-module-semantics! mod-decl file-sexp global-env)
  (let ((name (cadr mod-decl))
        (body (cddr mod-decl)))
    ;; missing_exports: reveals must exist in exported interfaces
    (check-missing-exports! name body global-env)
    ;; Per-item checks
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((reveal)
              (let ((type-name (cadr item))
                    (ty (caddr item)))
                ;; bad_reveal: check port coverage
                (check-reveal-ports! name type-name mod-decl global-env)
                ;; undeclared: check CHP body
                (if (and (pair? ty) (eq? (car ty) 'process))
                    (check-chp-undeclared! (cdr ty) global-env name))))
             ;; non_pure_const in module body
             ((const-def)
              (check-const-purity! (cadr item) (caddr item) body))
             (else #f))))
     body)))

;; Check that reveals exist in exported interfaces
(define (check-missing-exports! mod-name body global-env)
  (let ((exports-clause #f))
    ;; Find the exports clause
    (for-each
     (lambda (item)
       (if (and (pair? item) (eq? (car item) 'exports))
           (set! exports-clause item)))
     body)
    (if exports-clause
        ;; Only check if at least one exported interface actually exists
        (let ((any-intf-exists #f))
          (for-each
           (lambda (intf-name)
             (let ((ir (env-lookup global-env intf-name)))
               (if (and ir (interface-record? ir))
                   (set! any-intf-exists #t))))
           (cdr exports-clause))
          (if any-intf-exists
              (for-each
               (lambda (item)
                 (if (and (pair? item) (eq? (car item) 'reveal))
                     (let ((type-name (cadr item))
                           (found #f))
                       (for-each
                        (lambda (intf-name)
                          (let ((ir (env-lookup global-env intf-name)))
                            (if (and ir (interface-record? ir))
                                (if (interface-record-lookup ir type-name)
                                    (set! found #t)))))
                        (cdr exports-clause))
                       (if (not found)
                           (elab-error (string-append
                            "Semantic error: module '" mod-name
                            "' reveals type '" type-name
                            "' which is not declared in any exported interface ('"
                            (cadr exports-clause) "')."))))))
               body))))))

;; Check that revealed process has all ports from the interface
(define (check-reveal-ports! mod-name type-name mod-decl global-env)
  (let* ((exports-clause (find-exports mod-decl))
         (intf-names (if exports-clause (cdr exports-clause)
                        (list mod-name))))
    (let loop ((names intf-names))
      (if (pair? names)
          (let* ((ir (env-lookup global-env (car names)))
                 (type-decl (if (and ir (interface-record? ir))
                                (interface-record-lookup ir type-name)
                                #f)))
            (if (and type-decl (pair? type-decl)
                     (memq (car type-decl) '(type-opaque type-def type-branded)))
                (let ((proc-type (caddr type-decl)))
                  (if (and (pair? proc-type) (eq? (car proc-type) 'process-type))
                      ;; Get interface port names
                      (let ((intf-ports (process-ports proc-type)))
                        ;; Find the reveal body
                        (let ((reveal-item (find-reveal-item type-name
                                                              (cddr mod-decl))))
                          (if (and reveal-item
                                   (not (reveal-has-prs? reveal-item)))
                              (let* ((reveal-body (caddr reveal-item))
                                     (used-idents
                                      (if (and (pair? reveal-body)
                                               (eq? (car reveal-body) 'process))
                                          (collect-idents-from-blocks
                                           (cdr reveal-body))
                                          '())))
                                (for-each
                                 (lambda (port)
                                   (if (and (pair? port) (eq? (car port) 'port))
                                       (let ((pname (port-name port)))
                                         (if (not (member pname used-idents))
                                             (elab-error (string-append
                                              "Semantic error: revealed process type '"
                                              type-name "' is missing port '"
                                              pname "' declared in interface '"
                                              (car names) "'."))))))
                                 intf-ports)))))))
                (loop (cdr names))))))))

;; Check if a reveal contains a PRS block (ports are in text, not idents)
(define (reveal-has-prs? reveal-item)
  (let ((body (caddr reveal-item)))
    (if (and (pair? body) (eq? (car body) 'process))
        (let loop ((blocks (cdr body)))
          (cond
           ((null? blocks) #f)
           ((and (pair? (car blocks)) (eq? (car (car blocks)) 'prs)) #t)
           (else (loop (cdr blocks)))))
        #f)))

;; Find a reveal item in module body
(define (find-reveal-item type-name body)
  (cond
   ((null? body) #f)
   ((and (pair? (car body)) (eq? (car (car body)) 'reveal)
         (equal? (cadr (car body)) type-name))
    (car body))
   (else (find-reveal-item type-name (cdr body)))))

;; Collect all ident names from a list of blocks
(define (collect-idents-from-blocks blocks)
  (let loop ((bs blocks) (acc '()))
    (if (null? bs) acc
        (loop (cdr bs) (append (collect-all-idents (car bs)) acc)))))

;; Collect all ident names from an expression tree
(define (collect-all-idents expr)
  (cond
   ((not (pair? expr)) '())
   ((eq? (car expr) 'ident) (list (cadr expr)))
   (else
    (let loop ((xs (cdr expr)) (acc '()))
      (if (null? xs) acc
          (loop (cdr xs) (append (collect-all-idents (car xs)) acc)))))))

;; Check CHP blocks for undeclared identifiers
(define (check-chp-undeclared! blocks global-env mod-name)
  (let ((chp-env (make-env global-env)))
    ;; Register names from the module's interface
    (let ((ir (env-lookup global-env mod-name)))
      (if (and ir (interface-record? ir))
          (for-each
           (lambda (binding)
             (env-bind! chp-env (car binding) (cdr binding))
             ;; Register enum values and port names from type-defs
             (let ((val (cdr binding)))
               (if (and (pair? val)
                        (memq (car val) '(type-def type-opaque type-branded)))
                   (let ((ty (caddr val)))
                     (cond
                      ;; Register enum values
                      ((and (pair? ty) (eq? (car ty) 'enum-type))
                       (for-each
                        (lambda (ev)
                          (env-bind! chp-env ev 'enum-value))
                        (cdr ty)))
                      ;; Register port names from process-type
                      ((and (pair? ty) (eq? (car ty) 'process-type))
                       (for-each
                        (lambda (p)
                          (if (and (pair? p) (eq? (car p) 'port))
                              (env-bind! chp-env (port-name p) (port-type p))))
                        (process-ports ty))))))))
           (interface-record-bindings ir))))
    ;; Walk CHP statements
    (for-each
     (lambda (block)
       (if (and (pair? block) (eq? (car block) 'chp))
           (check-stmts-undeclared! (cdr block) chp-env)))
     blocks)))

(define (check-stmts-undeclared! stmts env)
  (for-each
   (lambda (stmt)
     (if (pair? stmt)
         (case (car stmt)
           ((var-decl) (env-bind! env (cadr stmt) (caddr stmt)))
           ((var-decl-init)
            (env-bind! env (cadr stmt) (caddr stmt))
            (check-expr-undeclared! (cadddr stmt) env))
           ((ghost-var-decl) (env-bind! env (cadr stmt) (caddr stmt)))
           ((ghost-var-decl-init)
            (env-bind! env (cadr stmt) (caddr stmt)))
           ((assign ghost-assign)
            ;; Check LHS
            (let ((lhs-name (expr->simple-name (cadr stmt))))
              (if (and lhs-name (not (env-lookup env lhs-name)))
                  (elab-error (string-append
                   "Semantic error: undeclared identifier '" lhs-name "'."))))
            ;; Check RHS expression for undeclared idents
            (check-expr-undeclared! (caddr stmt) env))
           ((send)
            ;; Check value expression (not channel name — ports are implicit)
            (check-expr-undeclared! (caddr stmt) env))
           ((recv) #f)
           ((seq loop par) (check-stmts-undeclared! (cdr stmt) env))
           ((sel)
            (for-each
             (lambda (g)
               (if (and (pair? g) (eq? (car g) 'guard))
                   (begin
                     (check-expr-undeclared! (cadr g) env)
                     (check-stmts-undeclared! (cddr g) env))))
             (cdr stmt)))
           ((assert print) (check-expr-undeclared! (cadr stmt) env))
           (else #f))))
   stmts))

;; Walk an expression tree checking for undeclared identifiers
(define (check-expr-undeclared! expr env)
  (if (pair? expr)
      (case (car expr)
        ((ident)
         (if (not (env-lookup env (cadr expr)))
             (elab-error (string-append
              "Semantic error: undeclared identifier '" (cadr expr) "'."))))
        ((int-lit hex-lit bool-lit string-lit) #f)
        (else
         (for-each (lambda (sub)
                     (if (pair? sub) (check-expr-undeclared! sub env)))
                   (cdr expr))))))

;; ---------------------------------------------------------------
;; Extends semantic checks: bad_replace, extends_bad_ports
;; ---------------------------------------------------------------

(define (check-extends-semantics! extends-decl file-sexp global-env)
  (let* ((extends-name (cadr extends-decl))
         (parent-name (caddr extends-decl))
         (parent-mod (find-file-decl 'module parent-name file-sexp)))
    (if parent-mod
        (for-each
         (lambda (item)
           (if (and (pair? item) (eq? (car item) 'replace))
               (let* ((inst-name (cadr item))
                      (new-type-expr (caddr item))
                      ;; Find original instance in parent's subcells
                      (orig-inst (find-instance-in-module inst-name parent-mod)))
                 (if orig-inst
                     (let* ((orig-type-expr (caddr orig-inst))
                            (orig-actuals-raw (cdr (cadddr orig-inst)))
                            (orig-actuals (map (lambda (a) (eval-const a global-env))
                                               orig-actuals-raw))
                            ;; Resolve original type
                            (orig-resolved (resolve-instance-type
                                            orig-type-expr orig-actuals global-env))
                            (orig-ports (if (process-type? orig-resolved)
                                           (process-ports orig-resolved) '()))
                            ;; Resolve replacement type — inherit original's actuals
                            ;; since replace X : NewType inherits the generic params
                            (new-resolved (resolve-instance-type
                                           new-type-expr orig-actuals global-env))
                            (new-ports (if (process-type? new-resolved)
                                          (process-ports new-resolved) '())))
                       ;; Check for extra ports in replacement
                       (let ((orig-names (map (lambda (p)
                                               (if (and (pair? p) (eq? (car p) 'port))
                                                   (port-name p) ""))
                                             orig-ports)))
                         (for-each
                          (lambda (np)
                            (if (and (pair? np) (eq? (car np) 'port))
                                (let ((pname (port-name np)))
                                  (if (not (member pname orig-names))
                                      (elab-error (string-append
                                       "Type error: replacement type '"
                                       (format-type-ref new-type-expr)
                                       "' has incompatible port signature with "
                                       "original instance '" inst-name
                                       "'. The replacement adds port '" pname
                                       "' which does not exist in the original wiring."))))))
                          new-ports))
                       ;; Check for port type and direction mismatches
                       (for-each
                        (lambda (op)
                          (if (and (pair? op) (eq? (car op) 'port))
                              (let* ((pname (port-name op))
                                     (orig-pt (resolve-type (port-type op) global-env))
                                     (orig-dir (port-dir op))
                                     (matching (find-port-by-name pname new-ports)))
                                (if matching
                                    (let ((new-pt (resolve-type (port-type matching)
                                                                global-env))
                                          (new-dir (port-dir matching)))
                                      ;; Direction check
                                      (if (not (eq? orig-dir new-dir))
                                          (elab-error (string-append
                                           "Type error: replacement type '"
                                           (format-type-ref new-type-expr)
                                           "' has incompatible port direction for '"
                                           pname "' in instance '" inst-name
                                           "'. Original is "
                                           (if (eq? orig-dir '-) "input (-)" "output (+)")
                                           " but replacement is "
                                           (if (eq? new-dir '-) "input (-)" "output (+)")
                                           ".")))
                                      ;; Type check
                                      (if (and (concrete-type? orig-pt)
                                               (concrete-type? new-pt)
                                               (not (type-equal? orig-pt new-pt)))
                                          (elab-error (string-append
                                           "Type error: replacement type '"
                                           (format-type-ref new-type-expr)
                                           "' has incompatible port signature with "
                                           "original instance '" inst-name
                                           "'. Port '" pname "' expects "
                                           (type->string orig-pt)
                                           " but replacement has "
                                           (type->string new-pt) "."))))))))
                        orig-ports)
                       ;; Check for missing ports in replacement
                       ;; Only when replacement has resolved ports (non-empty)
                       (if (pair? new-ports)
                           (let ((new-names (map (lambda (p)
                                                   (if (and (pair? p) (eq? (car p) 'port))
                                                       (port-name p) ""))
                                                 new-ports)))
                             (for-each
                              (lambda (op)
                                (if (and (pair? op) (eq? (car op) 'port))
                                    (let ((pname (port-name op)))
                                      (if (not (member pname new-names))
                                          (elab-error (string-append
                                           "Type error: replacement type '"
                                           (format-type-ref new-type-expr)
                                           "' is missing port '" pname
                                           "' required by original instance '"
                                           inst-name "'."))))))
                              orig-ports))))))))
         (cdddr extends-decl)))))

;; Find a top-level declaration by tag and name in file-sexp
(define (find-file-decl tag name file-sexp)
  (let loop ((decls (if (pair? file-sexp) (cdr file-sexp) '())))
    (cond
     ((null? decls) #f)
     ((and (pair? (car decls)) (eq? (car (car decls)) tag)
           (equal? (cadr (car decls)) name))
      (car decls))
     (else (loop (cdr decls))))))

;; Find an instance in a module's subcells
(define (find-instance-in-module inst-name mod-decl)
  (let loop ((items (cddr mod-decl)))
    (cond
     ((null? items) #f)
     ((and (pair? (car items)) (eq? (car (car items)) 'reveal))
      (let ((reveal-body (caddr (car items))))
        (if (and (pair? reveal-body) (eq? (car reveal-body) 'process))
            (let block-loop ((blocks (cdr reveal-body)))
              (cond
               ((null? blocks) (loop (cdr items)))
               ((and (pair? (car blocks)) (eq? (car (car blocks)) 'subcells))
                (let inst-loop ((insts (cdr (car blocks))))
                  (cond
                   ((null? insts) (block-loop (cdr blocks)))
                   ((and (pair? (car insts))
                         (eq? (car (car insts)) 'instance)
                         (equal? (cadr (car insts)) inst-name))
                    (car insts))
                   (else (inst-loop (cdr insts))))))
               (else (block-loop (cdr blocks)))))
            (loop (cdr items)))))
     (else (loop (cdr items))))))

;; Format a type expression for error messages
(define (format-type-ref t)
  (cond
   ((not (pair? t)) (if (string? t) t "?"))
   ((eq? (car t) 'qualified-type)
    (string-append (cadr t) "." (caddr t)))
   ((eq? (car t) 'named-type) (cadr t))
   (else (type->string t))))


;; ===================================================================
;; Helpers
;; ===================================================================

;; Build an interface-record from an interface sexp, resolving types
(define (build-interface-record intf-sexp env)
  (let* ((name (cadr intf-sexp))
         (body (cddr intf-sexp))
         (intf-env (make-env env))
         (bindings '()))

    ;; First pass: register functions, imports, and consts.
    ;; Functions must be registered before consts since consts may call them.
    ;; We do two sub-passes: (a) imports + functions, (b) consts.
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((import)
              (resolve-import-name! (cadr item) env)
              (let ((ir (env-lookup env (cadr item))))
                (if ir (env-import! intf-env ir))))
             ((import-as)
              (resolve-import-name! (cadr item) env)
              (let ((ir (env-lookup env (cadr item))))
                (if ir (env-import! intf-env ir (caddr item)))))
             ((func-def func-external)
              ;; Register function in env so const exprs can call it
              (env-bind! intf-env (cadr item) item))
             (else #f))))
     body)
    ;; Now evaluate consts (may call functions registered above)
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((const-def)
              (let ((val (eval-const (caddr item) intf-env)))
                (env-bind! intf-env (cadr item) `(const-def ,(cadr item) ,val))
                (set! bindings
                      (cons (cons (cadr item) `(const-def ,(cadr item) ,val))
                            bindings))))
             (else #f))))
     body)

    ;; Second pass: type-defs and other decls
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((type-def)
              (let ((resolved `(type-def ,(cadr item)
                                        ,(resolve-type (caddr item) intf-env))))
                (env-bind! intf-env (cadr item) resolved)
                (set! bindings (cons (cons (cadr item) resolved) bindings))))
             ((type-opaque)
              (let ((resolved `(type-opaque ,(cadr item)
                                           ,(resolve-type (caddr item) intf-env))))
                (env-bind! intf-env (cadr item) resolved)
                (set! bindings (cons (cons (cadr item) resolved) bindings))))
             ((type-branded)
              (let ((resolved `(type-branded ,(cadr item)
                                            ,(resolve-type (caddr item) intf-env))))
                (env-bind! intf-env (cadr item) resolved)
                (set! bindings (cons (cons (cadr item) resolved) bindings))))
             ((func-def func-external)
              (set! bindings (cons (cons (cadr item) item) bindings)))
             ((assume guarantee invariant ghost-var)
              (set! bindings (cons (cons (cadr item) item) bindings)))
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
                (let ((val (eval-const (caddr item) env)))
                  (env-bind! env (cadr item) `(const-def ,(cadr item) ,val))
                  `(const-def ,(cadr item) ,val)))
               ((type-def)
                (let ((resolved `(type-def ,(cadr item)
                                          ,(resolve-type (caddr item) env))))
                  (env-bind! env (cadr item) resolved)
                  resolved))
               ((type-opaque)
                `(type-opaque ,(cadr item)
                              ,(resolve-type (caddr item) env)))
               ((import import-as from-import from-import-as) item)
               (else item))))
       body))


;; Get port info for a revealed process type from the interface
(define (get-port-info mod-name type-name global-env mod-decl)
  ;; Try to find the interface that this module exports
  (let* ((exports-clause (find-exports mod-decl))
         (intf-names (if exports-clause (cdr exports-clause)
                        (list mod-name))))
    ;; Look through each exported interface for the type
    (let loop ((names intf-names))
      (if (null? names)
          '(ports)  ;; no ports found
          (let* ((ir (env-lookup global-env (car names)))
                 (type-decl (if (and ir (interface-record? ir))
                                (interface-record-lookup ir type-name)
                                #f)))
            (if (and type-decl (pair? type-decl)
                     (memq (car type-decl) '(type-opaque type-def type-branded)))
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
    (display (car sexp) port)
    (let ((rest (cdr sexp))
          (new-indent (+ indent 2)))
      (for-each
       (lambda (child)
         (newline port)
         (display (make-indent new-indent) port)
         (pp-sexp child port new-indent))
       rest))
    (display ")" port))))

(define (make-indent n)
  (let loop ((i 0) (acc '()))
    (if (>= i n) (list->string acc)
        (loop (+ i 1) (cons #\space acc)))))

(define (pp-flat-design design)
  (pp-sexp design (current-output-port) 0)
  (newline))


;; ===================================================================
;; Command-line driver
;; ===================================================================
;;
;; Usage: mscheme -e '(load "elaborate.scm") (elaborate-file "input.sexp")'
;; Or pipe parser output:
;;   cast3fe foo.cast3 | mscheme -e '(load "elaborate.scm") (elaborate-stdin)'

(define (elaborate-file filename)
  ;; Prepend the file's directory to the search path (don't replace it)
  (let* ((dir (file-directory filename))
         (sexp (call-with-input-file filename
                 (lambda (p) (read p)))))
    ;; Only reset import state if not already set by caller
    (if (null? *elab-parsed-files*)
        (begin
          (set! *elab-parsed-files* '())
          (set! *elab-loading-files* '())))
    ;; Prepend file directory to search path if not already present
    (if (and dir (not (member dir *elab-search-path*)))
        (set! *elab-search-path* (cons dir *elab-search-path*)))
    (let ((result (elaborate sexp)))
      (pp-flat-design result))))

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
;; Multi-file directory elaboration
;; ===================================================================
;;
;; elaborate-directory takes a design directory, pre-parses ALL .cast3
;; files in it, merges their declarations into a combined S-expression,
;; and elaborates the whole thing as a single compilation unit.
;;
;; This is the preferred entry point for multi-file designs:
;;   (elaborate-directory "cast3/designs/sha256")
;;
;; The merge strategy:
;;   1. List all .cast3 files in the directory
;;   2. Parse each with cast3fe
;;   3. Sort: *_types files first (dependencies before dependents)
;;   4. Merge all (cast3-file decl ...) into one (cast3-file decl1 ... declN ...)
;;   5. Elaborate the merged S-expression
;;
;; The search path is set to the directory so demand-loaded imports
;; still work for external dependencies.

;; List .cast3 files in a directory (via shell ls)
(define (list-cast3-files dir)
  (let* ((tmp (string-append "/tmp/elab_ls_" (number->string (length *elab-parsed-files*)) ".txt"))
         (ret (system (string-append "ls " dir "/*.cast3 > " tmp " 2>/dev/null"))))
    (if (= ret 0)
        (let loop ((lines '()))
          (let ((contents (call-with-input-file tmp
                            (lambda (p)
                              (let read-lines ((acc '()))
                                (let ((line (read-line p)))
                                  (if (eof-object? line)
                                      (reverse acc)
                                      (read-lines (cons line acc)))))))))
            contents))
        '())))

;; read-line: read one line from port (mscheme may not have this)
;; If not already defined, define it.
(define (read-line port)
  (let loop ((chars '()))
    (let ((c (read-char port)))
      (cond
       ((eof-object? c)
        (if (null? chars) c (list->string (reverse chars))))
       ((char=? c #\newline)
        (list->string (reverse chars)))
       (else (loop (cons c chars)))))))

;; Sort files: *_types.cast3 first, then alphabetical
(define (sort-cast3-files files)
  (let ((types '())
        (others '()))
    (for-each
     (lambda (f)
       (if (string-contains f "_types.cast3")
           (set! types (cons f types))
           (set! others (cons f others))))
     files)
    (append (reverse types) (reverse others))))

;; String contains check
(define (string-contains str sub)
  (let ((slen (string-length str))
        (sublen (string-length sub)))
    (let loop ((i 0))
      (cond
       ((> (+ i sublen) slen) #f)
       ((string=? (substring str i (+ i sublen)) sub) #t)
       (else (loop (+ i 1)))))))

;; Merge multiple parsed (cast3-file decl ...) into one
(define (merge-cast3-sexps sexps)
  (cons 'cast3-file
        (apply append
               (map (lambda (s)
                      (if (and (pair? s) (eq? (car s) 'cast3-file))
                          (cdr s)
                          '()))
                    sexps))))

;; Parse all .cast3 files in a directory and return list of S-expressions
(define (parse-directory dir)
  (let* ((files (list-cast3-files dir))
         (sorted (sort-cast3-files files)))
    (let loop ((fs sorted) (sexps '()))
      (if (null? fs) (reverse sexps)
          (let ((sexp (parse-cast3-file (car fs))))
            (if sexp
                (loop (cdr fs) (cons sexp sexps))
                (begin
                  (display (string-append "elaborate: failed to parse " (car fs) NL-elab))
                  (loop (cdr fs) sexps))))))))

;; Main entry point: elaborate all .cast3 files in a design directory
;;
;; Returns the elaborated flat-design S-expression.
;; Prints errors to stdout and returns #f if elaboration fails.
(define (elaborate-directory dir)
  ;; Reset import state
  (set! *elab-parsed-files* '())
  (set! *elab-loading-files* '())
  (set! *elab-errors* '())
  ;; Prepend dir to existing search path (preserves CAST3_PATH dirs set by caller)
  (let ((existing (filter (lambda (d) (not (string=? d dir))) *elab-search-path*)))
    (elab-set-search-path! (cons dir (if (member "." existing) existing
                                         (append existing (list "."))))))

  (let* ((sexps (parse-directory dir))
         (merged (merge-cast3-sexps sexps))
         (n-files (length sexps))
         (n-decls (- (length merged) 1)))
    (display (string-append "elaborate-directory: " dir
                            " (" (number->string n-files) " file(s), "
                            (number->string n-decls) " decl(s))" NL-elab))
    (elaborate merged)))

;; Convenience: elaborate a directory and write result to file
(define (elaborate-directory-to-file dir output-file)
  (let ((result (elaborate-directory dir)))
    (if result
        (if output-file
            (call-with-output-file output-file
              (lambda (p) (pp-sexp result p 0) (newline p)))
            (pp-flat-design result))
        (display (string-append "elaborate-directory: elaboration failed" NL-elab)))))


;; (Old type-check-flat-design! code removed — superseded by
;;  check-file-semantics! in Pass 6 and type-check-process! in Pass 5)

