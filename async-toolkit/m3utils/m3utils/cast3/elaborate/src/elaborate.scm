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
            ;; Find and parse the file
            (let* ((filename (interface-name->filename name))
                   (path (find-file-in-path filename)))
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

        ;; Anything else — try to recurse
        (else expr))))))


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
                        ;; Resolve the process type (may be qualified)
                        (resolved-proc-type
                         (resolve-type proc-type-expr env)))
                   (loop (cdr items)
                         (cons `(instance ,inst-name
                                         ,resolved-proc-type
                                         (actuals ,@resolved-actuals)
                                         (bindings ,@resolved-bindings))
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
                               (display (string-append
                                "elaborate warning: import not found: "
                                name NL))))))
                      ((import-as)
                       (let ((name (cadr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (env-lookup global-env name)))
                           (if ir (env-import! mod-env ir (caddr item))
                               (display (string-append
                                "elaborate warning: import not found: "
                                name NL))))))
                      ((from-import)
                       (let ((name (cadr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (env-lookup global-env name)))
                           (if ir (env-from-import! mod-env ir (caddr item))
                               (display (string-append
                                "elaborate warning: import not found: "
                                name NL))))))
                      ((from-import-as)
                       (let ((name (cadr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (env-lookup global-env name)))
                           (if ir (env-from-import! mod-env ir
                                                    (caddr item) (cadddr item))))))
                      (else #f))))
              (cddr decl))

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
           ;; TODO: extends/replace support
           #f))
     decls)

    ;; Build output
    `(flat-design ,@(reverse processes))))


;; ===================================================================
;; Helpers
;; ===================================================================

;; Build an interface-record from an interface sexp, resolving types
(define (build-interface-record intf-sexp env)
  (let* ((name (cadr intf-sexp))
         (body (cddr intf-sexp))
         (intf-env (make-env env))
         (bindings '()))

    ;; First pass: register consts so later decls can reference them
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
             ((import)
              (resolve-import-name! (cadr item) env)
              (let ((ir (env-lookup env (cadr item))))
                (if ir (env-import! intf-env ir))))
             ((import-as)
              (resolve-import-name! (cadr item) env)
              (let ((ir (env-lookup env (cadr item))))
                (if ir (env-import! intf-env ir (caddr item)))))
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
  ;; Set search path to the directory containing the input file
  (let* ((dir (file-directory filename))
         (sexp (call-with-input-file filename
                 (lambda (p) (read p)))))
    ;; Reset import state
    (set! *elab-parsed-files* '())
    (set! *elab-loading-files* '())
    (elab-set-search-path! (if dir (list dir ".") '(".")))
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
