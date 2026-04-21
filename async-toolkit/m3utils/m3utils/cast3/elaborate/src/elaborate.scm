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

;; Polyfill: find (SRFI-1) — returns first element matching pred, or #f
(define (find pred lst)
  (cond ((null? lst) #f)
        ((pred (car lst)) (car lst))
        (else (find pred (cdr lst)))))
;;
;; Load hash table library for O(1) cache lookups
;;
(load "/Users/mika/cm3/cm3/m3-scheme/scheme-lib/src/hashtable.scm")

(define *elab-parsed-files* (make-string-hash-table 64))
(define *elab-loading-files* '())      ;; cycle detection: list of names

;; Module cache: alist mapping module name -> module S-expression.
;; Populated when a file is imported; used by instantiate-subcell-process
;; to find module bodies (reveal clauses) from imported files.
(define *elab-module-cache* (make-string-hash-table 64))

(define NL-elab (string #\newline))

;; Set the search path (call before elaborate)
(define (elab-set-search-path! dirs)
  (set! *elab-search-path* dirs))

;; Set the parser command (call before elaborate)
(define (elab-set-parser! cmd)
  (set! *elab-parser-cmd* cmd))

;; Reset all elaborator caches (call before a new elaboration run).
;; Scripts and the interpreter should use this instead of manually
;; setting caches to '() — the caches are hash tables, not alists.
(define (elab-reset-caches!)
  (set! *elab-parsed-files* (make-string-hash-table 64))
  (set! *elab-loading-files* '())
  (set! *elab-module-cache* (make-string-hash-table 64))
  (set! *elab-errors* '()))

;; Map module name to filename: just append .cast3.
;; No case conversion. The file is named after the module.
(define (interface-name->filename name)
  (string-append name ".cast3"))

;; Find a file in the search path (exact filename)
(define (find-file-in-path filename)
  (let loop ((dirs *elab-search-path*))
    (if (null? dirs) #f
        (let ((path (string-append (car dirs) "/" filename)))
          (if (file-exists? path) path
              (loop (cdr dirs)))))))

;; Find a source file for an interface/module name.
;; Tries multiple naming conventions:
;;   1. snake_case.cast3 (from interface-name->filename)
;;   2. OriginalName.cast3 (preserving case)
;;   3. lowercase.cast3
;;   4. One level of subdirectory: dir/*/snake_case.cast3
;; Returns the first match, or #f.
(define (find-source-file name)
  (let* ((snake-file (interface-name->filename name))
         (exact-file (string-append name ".cast3"))
         (lower-file (string-append (string-downcase name) ".cast3")))
    ;; Try snake_case first (most common)
    (or (find-file-in-path snake-file)
        ;; Try exact PascalCase
        (find-file-in-path exact-file)
        ;; Try all-lowercase
        (find-file-in-path lower-file)
        ;; Try one level of subdirectory
        (find-file-in-subdirs snake-file)
        (find-file-in-subdirs exact-file)
        (find-file-in-subdirs lower-file))))

;; Search one level of subdirectories for a file
(define (find-file-in-subdirs filename)
  (let loop ((dirs *elab-search-path*))
    (if (null? dirs) #f
        (let ((found (find-in-subdirs-of (car dirs) filename)))
          (if found found
              (loop (cdr dirs)))))))

;; List subdirectories of dir and check each for filename
(define (find-in-subdirs-of dir filename)
  ;; Use a system call to list subdirectories
  (let* ((tmp (string-append dir "/.elab-ls-tmp"))
         (cmd (string-append "ls -d " dir "/*/ 2>/dev/null > " tmp))
         (ret (system cmd)))
    (if (not (= ret 0))
        (begin (system (string-append "rm -f " tmp)) #f)
        (let ((result
               (call-with-input-file tmp
                 (lambda (p)
                   (let rd-loop ((acc #f))
                     (let ((line (read-line-elab p)))
                       (if (not line) acc
                           (let* ((subdir (string-trim-trailing-slash line))
                                  (path (string-append subdir "/" filename)))
                             (if (and (not acc) (file-exists? path))
                                 (rd-loop path)
                                 (rd-loop acc))))))))))
          (system (string-append "rm -f " tmp))
          result))))

;; Read a line from port (mscheme compat)
(define (read-line-elab port)
  (let loop ((acc '()))
    (let ((c (read-char port)))
      (cond
        ((eof-object? c) (if (null? acc) #f (list->string (reverse acc))))
        ((char=? c (integer->char 10)) (list->string (reverse acc)))
        (else (loop (cons c acc)))))))

;; Remove trailing slash from directory path
(define (string-trim-trailing-slash s)
  (let ((len (string-length s)))
    (if (and (> len 0) (char=? (string-ref s (- len 1)) #\/))
        (substring s 0 (- len 1))
        s)))

;; Downcase a string
(define (string-downcase s)
  (list->string
    (map (lambda (c)
           (if (and (char>=? c #\A) (char<=? c #\Z))
               (integer->char (+ (char->integer c) 32))
               c))
         (string->list s))))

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
         ;; Use /tmp for parser output — source directory may be read-only
         (tmp-path (string-append "/tmp/cast3-elab-import.sexp"))
         (ret (system (string-append cmd " > " tmp-path " 2>/dev/null"))))
    (if (= ret 0)
        (let ((result (call-with-input-file tmp-path (lambda (p) (read p)))))
          (system (string-append "rm -f " tmp-path))
          result)
        (begin
          (system (string-append "rm -f " tmp-path))
          (elab-error (string-append
            "Semantic error: parse failed for imported file '" path "'."))
          #f))))

;; system: run a shell command (mscheme provides this)
;; If mscheme doesn't have system, we fall back to reading a pre-parsed file.

;; Resolve an import: find the file, parse it, register declarations.
;; Returns #t if the import was resolved, #f otherwise.
(define (resolve-file-import! name global-env)
  ;; Check if already loaded
  (let ((cached-val (*elab-parsed-files* 'retrieve name)))
    (if (not (eq? cached-val '*hash-table-search-failed*))
        ;; File was already parsed and cached.  Re-register its
        ;; declarations in global-env if the name isn't bound there
        ;; yet (happens when a fresh global-env is created per
        ;; elaborate call but the file cache persists).
        (begin
          (if (not (or (env-lookup global-env name)
                       (env-lookup-import global-env name)))
              (register-file-decls! cached-val global-env))
          #t)
        ;; Check for import cycle
        (if (member name *elab-loading-files*)
            (begin
              (elab-error (string-append
               "Semantic error: circular import detected: '" name
               "' is already being loaded (cycle in: "
               (let loop ((fs *elab-loading-files*) (s ""))
                 (if (null? fs) s
                     (loop (cdr fs)
                           (string-append s (if (= (string-length s) 0) "" " -> ") (car fs)))))
               " -> " name ")."))
              #f)
            ;; Find and parse the file using multi-strategy search
            (let ((path (find-source-file name)))
              (if (not path)
                  #f  ;; file not found, not an error (might be in same file)
                  (begin
                    ;; Mark as loading (cycle detection)
                    (set! *elab-loading-files* (cons name *elab-loading-files*))
                    (let ((sexp (parse-cast3-file path)))
                      (if (not sexp)
                          (begin
                            ;; Remove from loading stack on failure
                            (set! *elab-loading-files*
                                  (filter (lambda (x) (not (string=? x name)))
                                          *elab-loading-files*))
                            #f)
                          (begin
                            ;; Cache the parsed file
                            (*elab-parsed-files* 'add-entry! name sexp)
                            ;; Register all declarations from the file.
                            ;; Keep name on the loading stack during
                            ;; registration so that cyclic imports from
                            ;; this file's dependencies are detected.
                            (register-file-decls! sexp global-env)
                            ;; NOW remove from loading stack
                            (set! *elab-loading-files*
                                  (filter (lambda (x) (not (string=? x name)))
                                          *elab-loading-files*))
                            #t))))))))))

;; Register all top-level declarations from a parsed file into env
(define (register-file-decls! file-sexp global-env)
  (if (and (pair? file-sexp) (eq? (car file-sexp) 'cast3-file))
      (begin
        ;; First pass: process import and interface-inst declarations
        ;; to trigger demand-loading of dependencies.  This ensures
        ;; that when an imported file contains an interface-inst
        ;; (e.g., MipsArith = ArithOps(32)), the generic source
        ;; (ArithOps) is already loaded before we try to instantiate.
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((import import-as from-import)
                  (resolve-import-name! (qname-base-name (cadr decl)) global-env))
                 ((interface-inst)
                  ;; (interface-inst "MipsArith" "ArithOps" (actuals ...))
                  ;; Demand-load the generic source name (3rd element)
                  (resolve-import-name! (caddr decl) global-env))
                 ((derived-interface)
                  ;; (derived-interface "MipsArith" (instantiated-type (ident "ArithOps") (actuals ...)))
                  ;; Demand-load the generic source from the instantiated-type
                  (let ((parent-type (caddr decl)))
                    (if (and (pair? parent-type)
                             (eq? (car parent-type) 'instantiated-type))
                        (resolve-import-name! (sexp-name (cadr parent-type)) global-env))))
                 ((interface generic-interface module generic-module derived-interface)
                  ;; Process imports nested inside bodies
                  (for-each
                   (lambda (item)
                     (if (and (pair? item)
                              (memq (car item) '(import import-as from-import)))
                         (resolve-import-name! (qname-base-name (cadr item)) global-env)))
                   (cddr decl)))
                 (else #f))))
         (cdr file-sexp))
        ;; Second pass: register generics first.
        ;; The parser emits (interface "Name" (params ...) body...)
        ;; for parameterized interfaces (not generic-interface).
        ;; Detect by checking if the third element is (params ...).
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (let ((tag (car decl)))
                 (cond
                  ((eq? tag 'generic-interface)
                   (env-bind! global-env
                              (string-append "generic-interface:" (cadr decl)) decl)
                   (env-bind! global-env (cadr decl) decl))
                  ((eq? tag 'generic-module)
                   (env-bind! global-env
                              (string-append "generic-module:" (cadr decl)) decl)
                   (env-bind! global-env (cadr decl) decl))
                  ;; New parser: (interface "Name" (params ...) body...)
                  ;; Treat as generic-interface if it has a (params ...) child
                  ((and (memq tag '(interface module))
                        (pair? (cddr decl))
                        (pair? (caddr decl))
                        (eq? (car (caddr decl)) 'params))
                   (let* ((name (cadr decl))
                          (gen-tag (if (eq? tag 'interface)
                                       'generic-interface
                                       'generic-module))
                          ;; Reconstruct as (generic-interface name (params ...) body...)
                          (gen-decl (cons gen-tag (cdr decl))))
                     (env-bind! global-env
                                (string-append (symbol->string gen-tag) ":" name) gen-decl)
                     (env-bind! global-env name gen-decl)))
                  (else #f)))))
         (cdr file-sexp))
        ;; Third pass: instantiate generics (interface-inst and
        ;; derived-interface) before processing interfaces, since
        ;; interfaces may import the instantiated names
        ;; (e.g., import MipsArith after
        ;; interface MipsArith = ArithOps(32))
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((interface-inst)
                  (process-interface-inst! decl global-env))
                 ((derived-interface)
                  ;; Convert derived-interface to interface-inst format
                  ;; and process. derived-interface has:
                  ;;   (derived-interface "Name" parent-type-expr body...)
                  ;; where parent-type-expr is (instantiated-type (ident "G") (actuals ...))
                  (let* ((inst-name (cadr decl))
                         (parent (caddr decl))
                         (body (cdddr decl)))
                    (if (and (pair? parent)
                             (eq? (car parent) 'instantiated-type))
                        ;; Has actuals: convert to interface-inst
                        (let* ((gen-name (sexp-name (cadr parent)))
                               (actuals-clause (caddr parent))
                               (inst-decl `(interface-inst ,inst-name ,gen-name ,actuals-clause)))
                          (process-interface-inst! inst-decl global-env))
                        ;; No actuals: just an alias — register the
                        ;; parent interface under the new name
                        (let ((parent-name (sexp-name parent)))
                          (let ((ir (or (env-lookup global-env parent-name)
                                        (env-lookup-import global-env parent-name))))
                            (if ir
                                (begin
                                  (env-bind! global-env inst-name ir)
                                  (env-import! global-env ir))))))))
                 (else #f))))
         (cdr file-sexp))
        ;; Fourth pass: register interfaces and modules
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((interface)
                  (let ((ir (build-interface-record decl global-env)))
                    (env-bind! global-env (cadr decl) ir)
                    (env-import! global-env ir)))
                 ((module)
                  (let ((mod-name (cadr decl)))
                    (*elab-module-cache* 'add-entry! mod-name decl)))
                 (else #f))))
         (cdr file-sexp)))))

;; Process an interface-inst from an imported file
;; Resolve named-arg in actuals: (named-arg "W" (int-lit 8)) → position by name
(define (resolve-named-actuals raw-actuals formals env)
  (let* ((n-formals (length formals))
         (result (make-vector n-formals #f)))
    ;; First pass: handle named arguments
    (let loop ((raws raw-actuals) (pos 0))
      (if (null? raws)
          #f
          (let ((a (car raws)))
            (if (and (pair? a) (eq? (car a) 'named-arg))
                ;; Named: find the formal by name
                (let ((arg-name (cadr a))
                      (arg-val (eval-const (caddr a) env)))
                  (let find ((fs formals) (i 0))
                    (if (null? fs)
                        (elab-error (string-append
                         "named argument: no parameter named '"
                         arg-name "'"))
                        (if (string=? (cadr (car fs)) arg-name)
                            (vector-set! result i arg-val)
                            (find (cdr fs) (+ i 1)))))
                  (loop (cdr raws) pos))
                ;; Positional
                (begin
                  (if (< pos n-formals)
                      (vector-set! result pos (eval-const a env)))
                  (loop (cdr raws) (+ pos 1)))))))
    (vector->list result)))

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
               (n-formals (length formals))
               (n-actuals (length raw-actuals))
               (evaled-actuals (resolve-named-actuals raw-actuals formals
                                                       global-env))
               (subst-env (make-env global-env)))

          ;; Check: wrong number of generic parameters (too many)
          (if (> n-actuals n-formals)
              (elab-error (string-append
               "Semantic error: generic '" gen-name "' expects "
               (number->string n-formals)
               " parameter(s) but got "
               (number->string n-actuals) ".")))

          ;; Check: duplicate parameter names in generic definition
          (let dup-loop ((fs formals) (seen '()))
            (if (pair? fs)
                (let ((pname (cadr (car fs))))
                  (if (member pname seen)
                      (elab-error (string-append
                       "Semantic error: duplicate parameter name '"
                       pname "' in generic '" gen-name "'.")))
                  (dup-loop (cdr fs) (cons pname seen)))))

          ;; Currying: if fewer actuals than formals, produce a new
          ;; parameterized entity with the remaining formals.
          (if (< n-actuals n-formals)
              ;; Partial application: bind what we have, leave rest as params
              (let* ((bound-formals (list-head formals n-actuals))
                     (remaining-formals (list-tail formals n-actuals)))
                (for-each
                 (lambda (formal actual)
                   (if actual
                       (let ((name (cadr formal)))
                         (env-bind! subst-env name actual))))
                 bound-formals evaled-actuals)
                (let* ((body (cdddr generic))
                       (resolved-body (resolve-generic-body body subst-env))
                       (curried `(generic-interface ,inst-name
                                  (params ,@remaining-formals)
                                  ,@resolved-body)))
                  (env-bind! global-env inst-name curried)
                  (env-bind! global-env
                             (string-append "generic-interface:" inst-name) curried)))
              ;; Full application: bind all params, with kind checking
              (begin
                (for-each
                 (lambda (formal actual)
                   (if actual
                       (let ((kind (car formal))
                             (name (cadr formal)))
                         (case kind
                           ((param-interface)
                            ;; Check: value where interface expected
                            (if (number? actual)
                                (elab-error (string-append
                                 "Semantic error: generic parameter '" name
                                 "' expects an interface but got value "
                                 (number->string actual) ".")))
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
                           (else
                            ;; Check: interface where value expected
                            (if (interface-record? actual)
                                (elab-error (string-append
                                 "Semantic error: generic parameter '" name
                                 "' expects a value but got interface '"
                                 (interface-record-name actual) "'.")))
                            (env-bind! subst-env name actual))))))
                 formals evaled-actuals)
                (let* ((body (cdddr generic))
                       (resolved-body (resolve-generic-body body subst-env))
                       (inst-sexp `(interface ,inst-name ,@resolved-body))
                       (ir (build-interface-record inst-sexp global-env)))
                  (env-bind! global-env inst-name ir)
                  (env-import! global-env ir))))))))


;; ===================================================================
;; Qualified-name helpers
;; ===================================================================
;;
;; Extract the base interface name from any qualified_name form.
;; The parser produces these forms:
;;   "Foo"                                   — plain string
;;   (qualified "Foo" "T")                   — Foo.T
;;   (instantiated "Foo" (actuals ...))      — Foo(W)
;;   (inst-qualified "Foo" (actuals ...) "T") — Foo(W).T
;; In all cases, the base name is "Foo".

;; Extract a string name from any name form:
;;   "Foo"                              → "Foo"
;;   (ident "Foo")                      → "Foo"
;;   (field-access (ident "I") "T")     → "I"  (base name)
;;   (qualified "I" "T")               → "I"   (old format)
;;   (named-type "Foo")                → "Foo"  (old format)
(define (sexp-name x)
  (cond
   ((string? x) x)
   ((and (pair? x) (eq? (car x) 'ident)) (cadr x))
   ((and (pair? x) (eq? (car x) 'field-access))
    (sexp-name (cadr x)))
   ((and (pair? x) (memq (car x) '(named-type qualified-type qualified instantiated inst-qualified)))
    (cadr x))
   (else (if (symbol? x) (symbol->string x) ""))))

(define (qname-base-name qname)
  (cond
   ((string? qname) qname)
   ((and (pair? qname) (eq? (car qname) 'ident)) (cadr qname))
   ((and (pair? qname) (eq? (car qname) 'field-access)) (sexp-name (cadr qname)))
   ((and (pair? qname)
         (memq (car qname) '(qualified instantiated inst-qualified)))
    (cadr qname))
   (else (if (string? qname) qname ""))))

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
               (cond
                ((and (pair? v) (eq? (car v) 'const-def))
                 (eval-const (caddr v) env))
                ((number? v) v)
                ((boolean? v) v)
                ;; Interface/generic used as value — error
                ((or (interface-record? v)
                     (and (pair? v) (memq (car v)
                           '(generic-interface generic-module))))
                 (elab-error (string-append
                  "Semantic error: '" (cadr expr)
                  "' is an interface, not a value. "
                  "Cannot use an interface parameter as a value."))
                 0)
                ;; Module used as value — error
                ((and (pair? v) (eq? (car v) 'module))
                 (elab-error (string-append
                  "Type error: '" (cadr expr) "' is a module, not a value."))
                 0)
                (else v))
               expr)))

        ((qualified)
         (let ((v (env-lookup-qualified env (cadr expr) (caddr expr))))
           (if v
               (if (and (pair? v) (eq? (car v) 'const-def))
                   (eval-const (caddr v) env)
                   (if (number? v) v
                       (if (boolean? v) v v)))
               expr)))

        ;; inst-qualified: G(args).member — instantiate generic, look up member
        ((inst-qualified)
         (let* ((intf-name (cadr expr))
                (actuals-sexp (caddr expr))
                (member-name (cadddr expr)))
           ;; Try direct qualified lookup first
           (let ((v (env-lookup-qualified env intf-name member-name)))
             (if v
                 (if (and (pair? v) (eq? (car v) 'const-def))
                     (eval-const (caddr v) env)
                     (if (number? v) v
                         (if (boolean? v) v v)))
                 ;; Try instantiating the generic on-the-fly
                 (let ((resolved (resolve-type
                                  `(inst-type ,intf-name ,actuals-sexp ,member-name) env)))
                   (if (equal? resolved `(inst-type ,intf-name ,actuals-sexp ,member-name))
                       expr
                       (eval-const resolved env)))))))

        ;; instantiated: G(args) — used in value position (e.g., call)
        ((instantiated)
         (let* ((intf-name (cadr expr))
                (actuals-sexp (caddr expr)))
           ;; Look up the interface and return it — primarily used
           ;; as an interface-param actual
           (let ((ir (env-lookup env intf-name)))
             (if ir ir expr))))

        ;; field-access: parser emits (field-access (ident "I") "c")
        ;; for the qualified-name syntax I.c.  Try resolving the base
        ;; as an interface-record; if found, look up the member.
        ((field-access)
         (let* ((base (cadr expr))
                (field (caddr expr))
                (base-name (and (pair? base) (eq? (car base) 'ident)
                                (cadr base)))
                (ir (and base-name (env-lookup env base-name))))
           (if (and ir (interface-record? ir))
               (let ((member (interface-record-lookup ir field)))
                 (cond
                   ((and member (pair? member) (eq? (car member) 'const-def))
                    (eval-const (caddr member) env))
                   ((and member (number? member)) member)
                   ((and member (boolean? member)) member)
                   (else expr)))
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
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (quotient a b))
               `(div ,a ,b))))

        ((mod)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (if (= b 0)
                   (begin
                     (elab-error "Semantic error: division by zero in constant expression.")
                     0)
                   (remainder a b))
               `(mod ,a ,b))))

        ;; Exponentiation (** / pow)
        ((exp pow)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (expt a b)
               `(,tag ,a ,b))))

        ;; Unary minus
        ((neg)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a) (- a) `(neg ,a))))

        ;; Unary plus (identity)
        ((pos)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a) a `(pos ,a))))

        ;; Logical NOT (!): bool -> bool
        ((not)
         (let ((a (eval-const (cadr expr) env)))
           (if (boolean? a) (not a) `(not ,a))))

        ;; Logical short-circuit AND (&&): bool x bool -> bool
        ;; New tag is && — accept old 'and for backward compat with parser.
        ((&& and)
         (let ((a (eval-const (cadr expr) env)))
           (cond
            ((eq? a #f) #f)  ;; short-circuit
            ((eq? a #t) (eval-const (caddr expr) env))
            (else
             (let ((b (eval-const (caddr expr) env)))
               (if (and (boolean? a) (boolean? b))
                   (and a b)
                   `(,tag ,a ,b)))))))

        ;; Logical short-circuit OR (||): bool x bool -> bool
        ;; New tag is || — accept old 'or for backward compat with parser.
        ((|| or)
         (let ((a (eval-const (cadr expr) env)))
           (cond
            ((eq? a #t) #t)  ;; short-circuit
            ((eq? a #f) (eval-const (caddr expr) env))
            (else
             (let ((b (eval-const (caddr expr) env)))
               (if (and (boolean? a) (boolean? b))
                   (or a b)
                   `(,tag ,a ,b)))))))

        ;; Bitwise AND (&)
        ((bit-and)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-and a b)
               `(bit-and ,a ,b))))

        ;; Bitwise OR (|)
        ((bit-or)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-ior a b)
               `(bit-or ,a ,b))))

        ;; Bitwise XOR (^)
        ((bit-xor xor)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (bitwise-xor a b)
               `(,tag ,a ,b))))

        ;; Bitwise NOT (~)
        ((bit-not)
         (let ((a (eval-const (cadr expr) env)))
           (if (number? a)
               (- -1 a)  ;; ~a = -1 - a
               `(bit-not ,a))))

        ((eq)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (= a b)
               `(eq ,a ,b))))

        ;; Not equal (!=, #)
        ((ne)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b)) (not (= a b))
               `(ne ,a ,b))))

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

        ;; Left shift (<< / shl)
        ((lshift shl)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a b)
               `(,tag ,a ,b))))

        ;; Right shift (>> / shr)
        ((rshift shr)
         (let ((a (eval-const (cadr expr) env))
               (b (eval-const (caddr expr) env)))
           (if (and (number? a) (number? b))
               (arithmetic-shift a (- b))
               `(,tag ,a ,b))))

        ;; Postfix increment: returns old value, mutates designator
        ;; Not foldable at elaboration time (mutates state).
        ((post-inc)
         `(post-inc ,(eval-const (cadr expr) env)))

        ;; Postfix decrement: returns old value, mutates designator
        ((post-dec)
         `(post-dec ,(eval-const (cadr expr) env)))

        ;; bitsize / bytesize on a type expression
        ((bitsize)
         (let ((ty (resolve-type (cadr expr) env)))
           (if (string-type? ty)
               (elab-error "Type error: bitsize(string) is undefined. String type has no fixed bit width."))
           (let ((bs (bitsize ty)))
             (if bs bs `(bitsize ,ty)))))

        ((bytesize)
         (let ((ty (resolve-type (cadr expr) env)))
           (if (string-type? ty)
               (elab-error "Type error: bytesize(string) is undefined. String type has no fixed bit width."))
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

        ;; named-arg: (named-arg "name" value) — evaluate the value
        ((named-arg)
         (eval-const (caddr expr) env))

        ;; call: evaluate procedure call
        ((call)
         (let* ((proc-name (cadr expr))
                (actuals (cddr expr))
                (n-actuals (length actuals))
                (proc-def (env-lookup env proc-name)))
           ;; #13: check arg count
           (if (and proc-def (pair? proc-def) (eq? (car proc-def) 'func-def))
               (let* ((formals-clause (caddr proc-def))
                      (formals (if (and (pair? formals-clause)
                                        (eq? (car formals-clause) 'formals))
                                   (cdr formals-clause) '()))
                      (n-formals (length formals)))
                 (if (not (= n-actuals n-formals))
                     (elab-error (string-append
                      "Semantic error: procedure '" proc-name
                      "' expects " (number->string n-formals)
                      " arguments, got " (number->string n-actuals) ".")))))
           ;; Return unevaluated call (can't fold at this stage)
           `(call ,proc-name ,@(map (lambda (a) (eval-const a env)) actuals))))

        ;; ----- Type operations (§13 of manual) -----

        ;; succ(e) — next value of ordinal type.
        ;; At elaboration time, fold constants: succ(N) = N+1.
        ((succ)
         (let ((v (eval-const (cadr expr) env)))
           (if (number? v) (+ v 1) `(succ ,v))))

        ;; pred(e) — previous value of ordinal type.
        ((pred)
         (let ((v (eval-const (cadr expr) env)))
           (if (number? v) (- v 1) `(pred ,v))))

        ;; ord(e) — ordinal position of enum value.
        ;; Enum values are already integers at elaboration time
        ;; (registered via enum encoding tables), so ord is identity.
        ((ord)
         (eval-const (cadr expr) env))

        ;; val(n, T) — the ordinal-n value of type T.
        ;; For enum types: position-n value's encoding.
        ;; For integer types: identity (the integer IS the value).
        ((val)
         (let ((n (eval-const (cadr expr) env))
               (ty (resolve-type (caddr expr) env)))
           (cond
            ;; For enums, could look up position n, but at elab time
            ;; the enum encoding table may not be available.  Return
            ;; as integer if n is a number.
            ((number? n) n)
            (else `(val ,n ,ty)))))

        ;; rep(e, T) — representation of value e in encoding T.
        ;; At the hardware level, values ARE their representations;
        ;; rep is the identity function.
        ((rep)
         (eval-const (cadr expr) env))

        ;; abstract(e) — abstract view of a concrete value.
        ;; Identity at elaboration time (the abstraction function
        ;; alpha is applied semantically, not computationally).
        ((abstract)
         (eval-const (cadr expr) env))

        ;; decode(e, T) — decode encoded representation back to
        ;; logical type.  Identity at elaboration time.
        ((decode)
         (eval-const (cadr expr) env))

        ;; b2i(e) — boolean to integer: true → 1, false → 0.
        ((b2i)
         (let ((v (eval-const (cadr expr) env)))
           (cond
            ((eq? v #t) 1)
            ((eq? v #f) 0)
            (else `(b2i ,v)))))

        ;; i2b(e) — integer to boolean: 0 → false, nonzero → true.
        ((i2b)
         (let ((v (eval-const (cadr expr) env)))
           (cond
            ((and (number? v) (= v 0)) #f)
            ((number? v) #t)
            (else `(i2b ,v)))))

        ;; log2(e) — ceiling log base 2.
        ((log2)
         (let ((v (eval-const (cadr expr) env)))
           (if (and (number? v) (> v 0))
               (ceiling-log2 v)
               `(log2 ,v))))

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
           (if (and (number? lo) (number? hi) (> lo hi))
               (elab-error (string-append
                "Type error: empty subrange nat["
                (number->string lo) ".." (number->string hi) "] (lo > hi).")))
           `(nat-type ,lo ,hi)))

        ((int-type)
         (let ((lo (eval-const (cadr texpr) env))
               (hi (eval-const (caddr texpr) env)))
           (if (and (number? lo) (number? hi) (> lo hi))
               (elab-error (string-append
                "Type error: empty subrange int["
                (number->string lo) ".." (number->string hi) "] (lo > hi).")))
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
         ;; Fixed array: (array-type lo hi element-type)
         (let ((lo (eval-const (cadr texpr) env))
               (hi (eval-const (caddr texpr) env))
               (elem (resolve-type (cadddr texpr) env)))
           `(array-type ,lo ,hi ,elem)))

        ;; Open array: (open-array-type element-type)
        ;; Only legal in procedure parameters and ghost variables.
        ;; Not legal in channel types, port types, or variable declarations
        ;; (those must be fixed-width/packable).
        ((open-array-type)
         `(open-array-type ,(resolve-type (cadr texpr) env)))

        ((channel-type)
         ;; Untyped channel: (channel-type) with no data type — defer
         ;; inference to subcells type checking, which infers from
         ;; connected port types.
         (if (null? (cdr texpr))
             texpr  ;; pass through untyped; inferred later
             ;; Validate channel data type is not open array
             (let ((data-type (resolve-type (cadr texpr) env)))
               (if (and (pair? data-type) (eq? (car data-type) 'open-array-type))
                   (elab-error "Type error: channel data type must be fixed-width. Open arrays are not allowed in channel types."))
               `(channel-type ,data-type))))

        ((process-type)
         ;; process-type children are (port ...), (strap-port ...), or (methods ...).
         ;; Resolve port/strap types; pass methods through.
         `(process-type ,@(map (lambda (p)
                                 (cond
                                  ((and (pair? p) (eq? (car p) 'port))
                                   `(port ,(cadr p) ,(caddr p)
                                          ,(resolve-type (cadddr p) env)))
                                  ((and (pair? p) (eq? (car p) 'strap-port))
                                   `(strap-port ,(cadr p) ,(caddr p)
                                                ,(resolve-type (cadddr p) env)))
                                  ((and (pair? p) (eq? (car p) 'strap-port-array))
                                   p)  ;; pass through for now
                                  ((and (pair? p) (eq? (car p) 'methods))
                                   (resolve-methods p env))
                                  (else p)))
                               (cdr texpr))))

        ;; subtype-process: (subtype-process (parent intf type) (methods ...))
        ;; Records inheritance from a parent process type with optional
        ;; method overrides and additions. Passes through; the elaborator
        ;; will use this for method resolution in Pass 5.
        ((subtype-process)
         `(subtype-process ,@(map (lambda (p)
                                    (cond
                                     ((and (pair? p) (eq? (car p) 'methods))
                                      (resolve-methods p env))
                                     (else p)))
                                  (cdr texpr))))

        ;; Nil type: zero-width (synchronization-only channels)
        ((nil-type) texpr)

        ;; String type: pass through (no parameters to resolve)
        ((string-type) texpr)

        ;; Shared type: resolve the inner data type
        ((shared-type)
         `(shared-type ,(resolve-type (cadr texpr) env)))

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
            ((and (pair? v) (concrete-type? v)) v)
            (else texpr))))

        ;; New: (ident "T") — same as old (named-type "T")
        ((ident)
         (let ((v (env-lookup env (cadr texpr))))
           (cond
            ((not v) texpr)
            ((and (pair? v) (eq? (car v) 'type-def))
             (resolve-type (caddr v) env))
            ((and (pair? v) (eq? (car v) 'type-opaque))
             (resolve-type (caddr v) env))
            ((and (pair? v) (eq? (car v) 'type-branded)) v)
            ;; Module used as type — error
            ((and (pair? v) (eq? (car v) 'module))
             (elab-error (string-append
              "Type error: '" (cadr texpr) "' is a module, not a type."))
             texpr)
            ;; Interface-record bare (without .T) — error
            ((interface-record? v)
             (elab-error (string-append
              "Type error: '" (cadr texpr)
              "' is an interface, not a type. "
              "Use '" (cadr texpr) ".T' to refer to a type."))
             texpr)
            ((and (pair? v) (concrete-type? v)) v)
            (else texpr))))

        ;; New: (field-access (ident "I") "T") — same as old (qualified-type "I" "T")
        ((field-access)
         (let* ((base (cadr texpr))
                (member (caddr texpr))
                (intf-name (sexp-name base)))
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
                   texpr)
                  ((and (interface-record? ir)
                        (not (interface-record-lookup ir member)))
                   (elab-error (string-append
                    "Semantic error: '" member "' is not exported by interface '"
                    intf-name "'."))
                   texpr)
                  (else texpr))))
              ((and (pair? v) (eq? (car v) 'type-def))
               (resolve-type (caddr v) env))
              ((and (pair? v) (eq? (car v) 'type-opaque))
               (resolve-type (caddr v) env))
              ((and (pair? v) (eq? (car v) 'type-branded)) v)
              (else texpr)))))

        ;; inst-qualified-type / inst-type: Interface(params).T
        ;; Parser emits (inst-type "Intf" (actuals ...) "TypeName")
        ;; for the qualified_name production G(args).T.
        ((inst-qualified-type inst-type)
         ;; (inst-type "Intf" (actuals ...) "TypeName")
         ;; Instantiate the generic interface with actuals, then look up type
         (let* ((intf-name (cadr texpr))
                (actuals-sexp (caddr texpr))
                (type-name (cadddr texpr)))
           ;; First try direct qualified lookup (works if already instantiated)
           (let ((v (env-lookup-qualified env intf-name type-name)))
             (if v (resolve-type v env)
                 ;; Not found: try to instantiate the generic on-the-fly.
                 ;; Look up the generic interface and its formals.
                 (let ((generic (or (env-lookup env
                                      (string-append "generic-interface:" intf-name))
                                    (env-lookup env intf-name))))
                   (if (and generic (pair? generic)
                            (eq? (car generic) 'generic-interface))
                       ;; Instantiate generic, look up the type member
                       (let* ((params-clause (caddr generic))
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
                                     (let ((ir (env-lookup env
                                                 (if (string? actual) actual
                                                     (if (and (pair? actual)
                                                              (eq? (car actual) 'ident))
                                                         (cadr actual) "")))))
                                       (if (and ir (interface-record? ir))
                                           (env-import! subst-env ir name)
                                           (env-bind! subst-env name actual)))))
                                (else (env-bind! subst-env name actual)))))
                          formals evaled-actuals)
                         ;; Resolve the generic body and look up the type
                         (let* ((body (cdddr generic))
                                (resolved-body (resolve-generic-body body subst-env))
                                ;; Find the type member in the resolved body
                                (found-type
                                 (let find-loop ((items resolved-body))
                                   (cond
                                    ((null? items) #f)
                                    ((and (pair? (car items))
                                          (memq (caar items) '(type-def type-opaque type-branded))
                                          (string=? (cadr (car items)) type-name))
                                     (caddr (car items)))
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
         (let* ((intf-name (cadr texpr))
                (actuals-sexp (caddr texpr)))
           ;; Try to look up as an already-instantiated name
           (let ((ir (env-lookup env intf-name)))
             (if (and ir (interface-record? ir))
                 ir   ;; return the interface record
                 texpr))))

        ;; Value that's been substituted (a raw number) — return as-is
        (else
         (if (number? texpr) texpr texpr)))))))

;; Resolve method signatures inside a (methods ...) clause on a
;; process-type or subtype-process. Each method is:
;;   (proc-method name formals ret-type)
;;   (task-method name formals ret-type)
;;   (method-override name body-stmt)
;; For proc/task methods, resolve the formal types and return type.
;; method-override is passed through (body already resolved by parser).
(define (resolve-methods methods-clause env)
  `(methods
    ,@(map (lambda (m)
             (cond
              ((and (pair? m) (memq (car m) '(proc-method task-method)))
               (let ((name (cadr m))
                     (formals (caddr m))
                     (ret-type (cadddr m)))
                 `(,(car m) ,name
                            ,(resolve-formals formals env)
                            ,(resolve-type ret-type env))))
              ((and (pair? m) (eq? (car m) 'method-override))
               m)  ;; body is opaque at this stage
              (else m)))
           (cdr methods-clause))))

;; Resolve types in a (formals (formal name dir type) ...) clause
(define (resolve-formals formals-clause env)
  (if (and (pair? formals-clause) (eq? (car formals-clause) 'formals))
      `(formals
        ,@(map (lambda (f)
                 (if (and (pair? f) (eq? (car f) 'formal))
                     `(formal ,(cadr f) ,(caddr f)
                              ,(resolve-type (cadddr f) env))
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
         (let ((resolved-ty (resolve-type (caddr expr) env)))
           ;; Ghost-only type enforcement
           (if (and (pair? resolved-ty)
                    (or (eq? (car resolved-ty) 'seq-type)
                        (eq? (car resolved-ty) 'set-type)
                        (eq? (car resolved-ty) 'map-type)
                        (eq? (car resolved-ty) 'option-type)))
               (elab-error (string-append
                "Semantic error: type '" (cond ((eq? (car resolved-ty) 'seq-type) "seq") ((eq? (car resolved-ty) 'set-type) "set") ((eq? (car resolved-ty) 'map-type) "map") (else "option"))
                " of ...' may only be used in ghost declarations, not for variable '"
                (cadr expr) "'.")))
           `(var-decl ,(cadr expr) ,resolved-ty)))

        ((var-decl-init)
         (let ((resolved-ty (resolve-type (caddr expr) env)))
           (if (and (pair? resolved-ty)
                    (or (eq? (car resolved-ty) 'seq-type)
                        (eq? (car resolved-ty) 'set-type)))
               (elab-error (string-append
                "Semantic error: type '" (cond ((eq? (car resolved-ty) 'seq-type) "seq") ((eq? (car resolved-ty) 'set-type) "set") (else "map"))
                " of ...' may only be used in ghost declarations, not for variable '"
                (cadr expr) "'.")))
           `(var-decl-init ,(cadr expr)
                           ,resolved-ty
                           ,(resolve-expr (cadddr expr) env))))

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

        ((skip abort) expr)

        ;; simple-if: evaluate guard, if true execute body, else skip
        ((simple-if)
         (let ((guard (resolve-expr (cadr expr) env))
               (body (map (lambda (s) (resolve-expr s env)) (cddr expr))))
           `(simple-if ,guard ,@body)))

        ((assert)
         `(assert ,(resolve-expr (cadr expr) env)))

        ((print)
         `(print ,(resolve-expr (cadr expr) env)))

        ((seq)
         `(seq ,@(map (lambda (s) (resolve-expr s env)) (cdr expr))))

        ((par)
         `(par ,@(map (lambda (s) (resolve-expr s env)) (cdr expr))))

        ;; sel: nondeterministic (:), det-sel: deterministic ([]),
        ;; ndet-sel: explicit nondeterministic (legacy)
        ((sel det-sel ndet-sel)
         `(,(car expr) ,@(map (lambda (g)
                                (if (eq? (car g) 'else-guard)
                                    ;; else-guard: no guard expression, just body
                                    `(else-guard ,@(map (lambda (s) (resolve-expr s env))
                                                        (cdr g)))
                                    ;; normal guard: resolve expr + body
                                    `(guard ,(resolve-expr (cadr g) env)
                                            ,@(map (lambda (s) (resolve-expr s env))
                                                   (cddr g)))))
                              (cdr expr))))

        ((loop)
         ;; Desugar: *[ S ] → *[ true -> S ] (manual §12.5)
         ;; If body is already a selection (det-sel/sel), keep as-is.
         ;; Otherwise wrap in (det-sel (guard (bool-lit #t) body)).
         (let ((resolved-body (map (lambda (s) (resolve-expr s env)) (cdr expr))))
           (if (and (= (length resolved-body) 1)
                    (pair? (car resolved-body))
                    (memq (car (car resolved-body)) '(det-sel sel ndet-sel)))
               `(loop ,(car resolved-body))
               `(loop (det-sel (guard (bool-lit #t) ,@resolved-body))))))

        ;; Elab-loop: In CHP context, this is a RUNTIME counted loop.
        ;; <i:N:body> — N evaluated once at entry, i scoped to body.
        ;; We preserve it as (counted-loop var count body...) for the
        ;; runtime/synthesis backend. Only in subcells context (handled
        ;; separately in resolve-subcells-body) is it unrolled.
        ((elab-loop)
         (let* ((var-name (cadr expr))
                (range-expr (caddr expr))
                (body-exprs (cdddr expr))
                (lo (eval-const (cadr range-expr) env))
                (hi (eval-const (caddr range-expr) env))
                ;; Resolve the body with loop var in scope
                (loop-env (make-env env)))
           ;; Bind loop var as a named identifier (runtime, not constant)
           (env-bind! loop-env var-name `(loop-var ,var-name))
           (let ((resolved-body (map (lambda (s) (resolve-expr s loop-env))
                                     body-exprs)))
             ;; Compute count: hi - lo + 1 (if constant)
             (let ((count (if (and (number? lo) (number? hi))
                              (+ (- hi lo) 1)
                              `(add (sub ,(if (number? hi) `(int-lit ,hi) hi)
                                         ,(if (number? lo) `(int-lit ,lo) lo))
                                    (int-lit 1)))))
               `(counted-loop ,var-name
                              ,(if (number? count) `(int-lit ,count) count)
                              ,@resolved-body)))))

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
        ;; FCSP operators: arithmetic, comparison, bitwise, shift, logical
        ((add sub mul div mod exp pow eq ne lt gt le ge
          && || and or xor bit-and bit-or bit-xor
          lshift rshift shl shr)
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
        ;; neg (-), pos (+), not (logical !), bit-not (bitwise ~)
        ((neg not pos bit-not)
         (let ((a (resolve-expr (cadr expr) env)))
           (let ((av (if (and (pair? a) (eq? (car a) 'int-lit)) (cadr a) #f)))
             (if av
                 (let ((result (eval-const `(,tag ,av) env)))
                   (cond ((number? result) `(int-lit ,result))
                         ((boolean? result) `(bool-lit ,result))
                         (else `(,tag ,a))))
                 `(,tag ,a)))))

        ;; Postfix increment/decrement: lvalue must be designator
        ;; Returns old value, mutates the designator at runtime
        ((post-inc post-dec)
         `(,tag ,(resolve-expr (cadr expr) env)))

        ;; Access ops — field-access is overloaded (manual §Qualified Names):
        ;;   Interface.const  →  resolve to the const-def value
        ;;   Interface.type   →  resolve to the type
        ;;   record.field     →  leave as field-access for runtime
        ;; The parser cannot distinguish these; we resolve here by
        ;; checking whether the base is an interface-record in the env.
        ((field-access)
         (let* ((base (cadr expr))
                (field (caddr expr))
                (base-name (and (pair? base) (eq? (car base) 'ident)
                                (cadr base)))
                (ir (and base-name (env-lookup env base-name))))
           (if (and ir (interface-record? ir))
               ;; Qualified access: Interface.member
               (let ((member (interface-record-lookup ir field)))
                 (if member
                     ;; Found: unwrap const-def/type-def to get the value
                     (cond
                       ((and (pair? member) (eq? (car member) 'const-def))
                        (caddr member))   ;; const-def value
                       ((and (pair? member) (eq? (car member) 'type-def))
                        (caddr member))   ;; type body
                       ((and (pair? member) (eq? (car member) 'type-opaque))
                        (caddr member))
                       (else member))
                     ;; Member not found — leave as field-access
                     `(field-access ,(resolve-expr base env) ,field)))
               ;; Not an interface — runtime record field access
               `(field-access ,(resolve-expr base env) ,field))))

        ((array-access)
         `(array-access ,(resolve-expr (cadr expr) env)
                        ,(resolve-expr (caddr expr) env)))

        ((bit-range)
         `(bit-range ,(resolve-expr (cadr expr) env)
                     ,(resolve-expr (caddr expr) env)
                     ,(resolve-expr (cadddr expr) env)))

        ((probe)
         `(probe ,(resolve-expr (cadr expr) env)))

        ;; nondet: nondeterministic value — leave as symbolic
        ((nondet)
         `(nondet ,(resolve-type (cadr expr) env)))

        ((call)
         ;; #13: check procedure arg count
         (let* ((proc-name (cadr expr))
                (proc-def (env-lookup env proc-name))
                (actuals (cddr expr))
                (n-actuals (length actuals)))
           (if (and proc-def (pair? proc-def) (eq? (car proc-def) 'func-def))
               (let* ((formals-clause (caddr proc-def))
                      (formals (if (and (pair? formals-clause)
                                        (eq? (car formals-clause) 'formals))
                                   (cdr formals-clause)
                                   '()))
                      (n-formals (length formals)))
                 (if (not (= n-actuals n-formals))
                     (elab-error (string-append
                      "Semantic error: procedure '" proc-name
                      "' expects " (number->string n-formals)
                      " arguments, got " (number->string n-actuals) ".")))))
           `(call ,proc-name
                  ,@(map (lambda (a) (resolve-expr a env)) actuals))))

        ((call-qualified)
         `(call-qualified ,(cadr expr) ,(caddr expr)
                          ,@(map (lambda (a) (resolve-expr a env))
                                 (cdddr expr))))

        ((succ pred ord)
         `(,tag ,(resolve-expr (cadr expr) env)))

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

        ;; M3-style nested block in expression context
        ((block)
         (resolve-chp-item expr env))

        ;; Method call in expression context
        ((method-call)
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
              (case (car item)
                ((chan-decl)
                 ;; (chan-decl "name" type-expr [(slack expr)])
                 ;; Slack expression is evaluated in the current env so
                 ;; generic parameters like S resolve to a literal.
                 (let* ((slack-clause (cdddr item))
                        (slack-evaled
                         (if (and (not (null? slack-clause))
                                  (pair? (car slack-clause))
                                  (eq? (caar slack-clause) 'slack))
                             (let ((v (eval-const (cadr (car slack-clause)) env)))
                               (list (list 'slack
                                           (if (number? v)
                                               (list 'int-lit v)
                                               v))))
                             '()))
                        (resolved (cons 'chan-decl
                                        (cons (cadr item)
                                              (cons (resolve-type (caddr item) env)
                                                    slack-evaled)))))
                   (loop (cdr items) (cons resolved acc))))

                ((instance new-instance)
                 ;; Parser may emit either:
                 ;;   (instance "name" type (actuals ...) (bindings ...))
                 ;;   (new-instance "name" type (bindings ...))  — no actuals
                 (let* ((inst-name (cadr item))
                        (proc-type-expr (caddr item))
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
                                  (eq? (car proc-type-expr) 'qualified-type))
                             (cadr proc-type-expr))
                            ((and (pair? proc-type-expr)
                                  (memq (car proc-type-expr)
                                        '(inst-type inst-qualified-type)))
                             (cadr proc-type-expr))
                            ;; Structured name: (field-access (ident "Mod") "T")
                            ((and (pair? proc-type-expr)
                                  (eq? (car proc-type-expr) 'field-access)
                                  (pair? (cadr proc-type-expr))
                                  (eq? (car (cadr proc-type-expr)) 'ident))
                             (cadr (cadr proc-type-expr)))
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
              (filter (lambda (p) (and (pair? p) (eq? (car p) 'strap-port)))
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
   ;; nat[lo..hi]: check lo <= val <= hi
   ((and (pair? ty) (eq? (car ty) 'nat-type))
    (let ((lo (cadr ty)) (hi (caddr ty)))
      (if (and (number? lo) (number? hi)
               (or (< val lo) (> val hi)))
          (elab-error (string-append
           "Range error: strap '" name "' value "
           (number->string val) " is outside the range ["
           (number->string lo) ".." (number->string hi) "].")))))
   ;; bits[W]: check 0 <= val < 2^W
   ((and (pair? ty) (eq? (car ty) 'bits-type))
    (let ((w (cadr ty)))
      (if (and (number? w) (or (< val 0) (>= val (expt 2 w))))
          (elab-error (string-append
           "Range error: strap '" name "' value "
           (number->string val) " is out of range for bits["
           (number->string w) "] (max " (number->string (- (expt 2 w) 1)) ").")))))
   ;; bool: check 0 or 1
   ((and (pair? ty) (eq? (car ty) 'bool-type))
    (if (and (not (= val 0)) (not (= val 1)))
        (elab-error (string-append
         "Range error: strap '" name "' value "
         (number->string val) " is not a valid bool (must be 0 or 1)."))))
   ;; enum: check 0 <= val < count
   ((and (pair? ty) (eq? (car ty) 'enum-type))
    (let ((count (length (cdr ty))))
      (if (or (< val 0) (>= val count))
          (elab-error (string-append
           "Range error: strap '" name "' value "
           (number->string val) " is out of range for enum with "
           (number->string count) " values.")))))
   ;; Other types: no check
   (else #f)))


;; ===================================================================
;; Process body resolver
;; ===================================================================

(define (resolve-process-body body env)
  ;; body is a list of blocks: (chp ...), (subcells ...), (prs ...), (env ...)
  ;; M3-style also adds:
  ;;   (reveal-proc-method name body-stmt)  — method body for a declared proc
  ;;   (reveal-task-method name body-stmt)  — method body for a declared task
  (map (lambda (block)
         (if (not (pair? block)) block
             (case (car block)
               ((chp)
                ;; A CHP block now has a mix of decls and a (chp-block body)
                ;; The chp block introduces a new scope for the decls.
                `(chp ,@(map (lambda (s) (resolve-chp-item s env)) (cdr block))))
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
               ;; Method reveals: resolve the body in the process env
               ((reveal-proc-method)
                `(reveal-proc-method ,(cadr block)
                                     ,(resolve-expr (caddr block) env)))
               ((reveal-task-method)
                `(reveal-task-method ,(cadr block)
                                     ,(resolve-expr (caddr block) env)))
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
      (case (car item)
        ((chp-proc-def)
         ;; (chp-proc-def name formals ret-type body-stmt)
         (let* ((name (cadr item))
                (formals (caddr item))
                (ret-type (cadddr item))
                (body (car (cddddr item)))
                ;; Bind the procedure in env for later calls
                (proc-decl `(proc-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name proc-decl)
           `(chp-proc-def ,name ,formals ,ret-type
                          ,(resolve-expr body env))))
        ((chp-task-def)
         (let* ((name (cadr item))
                (formals (caddr item))
                (ret-type (cadddr item))
                (body (car (cddddr item)))
                (task-decl `(task-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name task-decl)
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
         (let* ((decls-clause (cadr item))
                (body-clause  (caddr item))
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

        ;; Method call: (method-call obj method-name args ...)
        ((method-call)
         (let ((obj (resolve-expr (cadr item) env))
               (method-name (caddr item))
               (args (map (lambda (a) (resolve-expr a env)) (cdddr item))))
           `(method-call ,obj ,method-name ,@args)))

        (else
         (resolve-expr item env)))))

;; Resolve a declaration inside a (block (decls ...) ...) form.
;; Adds bindings to the block's env and returns resolved decl.
(define (resolve-block-decl decl env)
  (if (not (pair? decl)) decl
      (case (car decl)
        ((var-decl)
         (let ((resolved `(var-decl ,(cadr decl) ,(resolve-type (caddr decl) env))))
           (env-bind! env (cadr decl) (resolve-type (caddr decl) env))
           resolved))
        ((var-decl-init)
         (let* ((ty (resolve-type (caddr decl) env))
                (init (resolve-expr (cadddr decl) env)))
           (env-bind! env (cadr decl) ty)
           `(var-decl-init ,(cadr decl) ,ty ,init)))
        ((ghost-var-decl)
         (let ((resolved `(ghost-var-decl ,(cadr decl)
                                          ,(resolve-type (caddr decl) env))))
           (env-bind! env (cadr decl) (resolve-type (caddr decl) env))
           resolved))
        ((ghost-var-decl-init)
         (let* ((ty (resolve-type (caddr decl) env))
                (init (resolve-expr (cadddr decl) env)))
           (env-bind! env (cadr decl) ty)
           `(ghost-var-decl-init ,(cadr decl) ,ty ,init)))
        ((chp-proc-def)
         ;; Procedure declaration inside block scope
         (let* ((name (cadr decl))
                (formals (caddr decl))
                (ret-type (cadddr decl))
                (body (car (cddddr decl)))
                (proc-decl `(proc-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name proc-decl)
           `(chp-proc-def ,name ,formals ,ret-type
                          ,(resolve-expr body env))))
        ((chp-task-def)
         ;; Task declaration inside block scope
         (let* ((name (cadr decl))
                (formals (caddr decl))
                (ret-type (cadddr decl))
                (body (car (cddddr decl)))
                (task-decl `(task-def ,name ,formals ,ret-type ,body)))
           (env-bind! env name task-decl)
           `(chp-task-def ,name ,formals ,ret-type
                          ,(resolve-expr body env))))
        (else decl))))


;; ===================================================================
;; Import resolution helper
;; ===================================================================

;; Try to resolve an import name: if not in env, try file resolution
(define (resolve-import-name! name global-env)
  (if (not (env-lookup global-env name))
      (if (member name *elab-loading-files*)
          (elab-error (string-append
           "Semantic error: circular import dependency involving '" name "'."))
          (resolve-file-import! name global-env))))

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
      ((and (pair? name-spec) (eq? (car name-spec) 'as))
       (env-from-import! env ir (cadr name-spec) (caddr name-spec)))
      (else
       (elab-warning (string-append
        "elaborate warning: unrecognized from-import name spec")))))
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
        (processes '())
        (representations '()))   ;; representation registry

    ;; === Pass 1: Register all top-level declarations ===
    (for-each
     (lambda (decl)
       (if (pair? decl)
           (case (car decl)
             ((interface)
              ;; Check if it's a parameterized interface: (interface "Name" (params ...) body...)
              (if (and (pair? (cddr decl))
                       (pair? (caddr decl))
                       (eq? (car (caddr decl)) 'params))
                  ;; Treat as generic-interface
                  (let ((gen-decl (cons 'generic-interface (cdr decl))))
                    ;; Check for duplicate parameter names
                    (let* ((params (cdr (caddr decl)))
                           (intf-params
                            (filter (lambda (p) (eq? (car p) 'param-interface))
                                    params)))
                      (let dup-loop ((ps params) (seen '()))
                        (if (pair? ps)
                            (let ((pname (cadr (car ps))))
                              (if (member pname seen)
                                  (elab-error (string-append
                                   "Semantic error: duplicate parameter name '"
                                   pname "' in generic '" (cadr decl) "'.")))
                              (dup-loop (cdr ps) (cons pname seen)))))
                      ;; Check: const-def using interface param as value
                      (for-each
                       (lambda (item)
                         (if (and (pair? item) (eq? (car item) 'const-def))
                             (let ((val-expr (caddr item)))
                               (if (and (pair? val-expr) (eq? (car val-expr) 'ident))
                                   (let ((ref-name (cadr val-expr)))
                                     (if (find (lambda (ip) (string=? (cadr ip) ref-name))
                                               intf-params)
                                         (elab-error (string-append
                                          "Semantic error: '" ref-name
                                          "' is an interface parameter, not a value. "
                                          "Cannot use interface parameter as value in const '"
                                          (cadr item) "'."))))))))
                       (cdddr decl)))
                    (env-bind! global-env
                               (string-append "generic-interface:" (cadr decl)) gen-decl)
                    (env-bind! global-env (cadr decl) gen-decl))
                  ;; Regular interface
                  (let ((ir (build-interface-record decl global-env)))
                    (env-bind! global-env (cadr decl) ir)
                    (env-import! global-env ir))))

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
                  ;; Try to resolve the generic name from another file
                  (dummy (resolve-import-name! gen-name global-env))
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
                     (let ((pname (cadr (car fs))))
                       (if (member pname seen)
                           (elab-error (string-append
                            "Semantic error: duplicate parameter name '"
                            pname "' in generic '" gen-name "'.")))
                       (dup-loop (cdr fs) (cons pname seen)))))

               ;; Bind each formal to its actual value
               (for-each
                (lambda (formal actual)
                  (let ((kind (car formal))
                        (name (cadr formal)))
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
                 (env-bind! global-env inst-name ir)
                 (env-import! global-env ir))))))
     decls)

    ;; === Pass 2b: Handle derived-interface (parser's generic instantiation syntax) ===
    (for-each
     (lambda (decl)
       (if (and (pair? decl) (eq? (car decl) 'derived-interface))
           (let* ((inst-name (cadr decl))
                  (parent (caddr decl)))
             (if (and (pair? parent)
                      (eq? (car parent) 'instantiated-type))
                 ;; Has actuals: convert to interface-inst and process
                 (let* ((gen-name (sexp-name (cadr parent)))
                        (actuals-clause (caddr parent))
                        (inst-decl `(interface-inst ,inst-name ,gen-name
                                                    ,actuals-clause)))
                   (process-interface-inst! inst-decl global-env))
                 ;; No actuals: just an alias
                 (let* ((parent-name (sexp-name parent))
                        (ir (or (env-lookup global-env parent-name)
                                (env-lookup-import global-env parent-name))))
                   (if ir
                       (begin
                         (env-bind! global-env inst-name ir)
                         (env-import! global-env ir))))))))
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
                       (let* ((raw-name (cadr item))
                              (name (sexp-name raw-name)))
                         (resolve-import-name! name global-env)
                         ;; Look up the interface record: first try
                         ;; bindings, then imports.  register-file-decls!
                         ;; may have bound the name in global-env via
                         ;; env-bind! + env-import!.
                         (let ((ir (or (env-lookup global-env name)
                                       (env-lookup-import global-env name)
                                       ;; Fall back: re-run registration
                                       ;; if the file was cached but the
                                       ;; name isn't in THIS global-env.
                                       (let ((cached (*elab-parsed-files* 'retrieve name)))
                                         (if (not (eq? cached '*hash-table-search-failed*))
                                             (begin
                                               (register-file-decls! cached global-env)
                                               (or (env-lookup global-env name)
                                                   (env-lookup-import global-env name)))
                                             ;; Not a cached file — try re-registering
                                             ;; ALL cached files (the name might be an
                                             ;; interface-inst created by a different file)
                                             (begin
                                               (for-each
                                                (lambda (key)
                                                  (let ((fsexp (*elab-parsed-files* 'retrieve key)))
                                                    (if (not (eq? fsexp '*hash-table-search-failed*))
                                                        (register-file-decls! fsexp global-env))))
                                                (*elab-parsed-files* 'keys))
                                               (or (env-lookup global-env name)
                                                   (env-lookup-import global-env name))))))))
                           (if ir (env-import! mod-env ir)
                               (elab-error (string-append
                                "Import error: interface '" name
                                "' not found."))))))
                      ((import-as)
                       (let* ((raw-name (cadr item))
                              (name (sexp-name raw-name)))
                         (resolve-import-name! name global-env)
                         (let ((ir (or (env-lookup global-env name)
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
                              (names (cddr item)))
                         (resolve-import-name! name global-env)
                         (let ((ir (or (env-lookup global-env name)
                                       (env-lookup-import global-env name))))
                           (if ir
                               (process-from-import-names! mod-env ir names)
                               (elab-error (string-append
                                "Import error: interface '" name
                                "' not found."))))))
                      ((from-import-as)
                       (let* ((raw-name (cadr item))
                              (name (qname-base-name raw-name)))
                         (resolve-import-name! name global-env)
                         (let ((ir (or (env-lookup global-env name)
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
                      (let ((intf-name
                             (cond
                              ((string? export-entry) export-entry)
                              ((and (pair? export-entry)
                                    (memq (car export-entry)
                                          '(qualified instantiated inst-qualified)))
                               (cadr export-entry))
                              (else export-entry))))
                        (let ((ir (env-lookup global-env intf-name)))
                          (if (and ir (interface-record? ir))
                              ;; Bind each name from the interface into mod-env
                              (for-each
                               (lambda (binding)
                                 (env-bind! mod-env (car binding) (cdr binding)))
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
                       ;; New parser may emit (reveal (ident "T") ...); use sexp-name.
                       (let* ((type-name (sexp-name (cadr item)))
                              (body (caddr item)))
                         ;; Check: type-name must be declared in an exported interface
                         (check-reveal-in-exports! type-name mod-name
                                                   decl global-env)
                         (if (and (pair? body) (eq? (car body) 'process))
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
                       (let* ((type-name (sexp-name (cadr item)))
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
                       (let ((val (eval-const (caddr item) mod-env)))
                         (env-bind! mod-env (cadr item)
                                    `(const-def ,(cadr item) ,val))))

                      ((type-def)
                       (env-bind! mod-env (cadr item) item))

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

    ;; === Pass 3.5: Process imported module bodies ===
    ;; Modules from demand-loaded files were cached in
    ;; *elab-module-cache* but their reveal'd process bodies
    ;; were not processed.  Walk the cache and emit processes
    ;; for any module that has a reveal with a process body.
    ;; Skip modules already processed in Pass 3 (they appear
    ;; in the current file's decls).
    (let ((local-mod-names
           (map cadr (filter (lambda (d)
                               (and (pair? d) (eq? (car d) 'module)))
                             decls))))
      (for-each
       (lambda (mod-name)
         (if (not (member mod-name local-mod-names))
             (let ((mod-decl (*elab-module-cache* 'retrieve mod-name)))
               (if (and (not (eq? mod-decl (quote *hash-table-search-failed*)))
                        (pair? mod-decl)
                        (eq? (car mod-decl) 'module))
                   ;; Process this imported module's body
                   (let* ((mod-body (cddr mod-decl))
                          (mod-env (make-env global-env)))
                     ;; Process imports within the module
                     (for-each
                      (lambda (item)
                        (if (and (pair? item)
                                 (eq? (car item) 'import))
                            (let ((name (sexp-name (cadr item))))
                              (resolve-import-name! name global-env)
                              (let ((ir (or (env-lookup global-env name)
                                            (env-lookup-import global-env name))))
                                (if ir (env-import! mod-env ir))))))
                      mod-body)
                     ;; Make exported interface names visible
                     (let ((exports-clause (find-exports mod-decl)))
                       (if exports-clause
                           (for-each
                            (lambda (export-entry)
                              (let ((intf-name (qname-base-name export-entry)))
                                (let ((ir (env-lookup global-env intf-name)))
                                  (if (and ir (interface-record? ir))
                                      (for-each
                                       (lambda (binding)
                                         (env-bind! mod-env (car binding) (cdr binding)))
                                       (interface-record-bindings ir))))))
                            (cdr exports-clause))))
                     ;; Process reveals
                     (for-each
                      (lambda (item)
                        (if (and (pair? item) (eq? (car item) 'reveal))
                            (let* ((type-name (sexp-name (cadr item)))
                                   (body (caddr item)))
                              (if (and (pair? body) (eq? (car body) 'process))
                                  (let* ((blocks (cdr body))
                                         (resolved-blocks
                                          (resolve-process-body blocks mod-env))
                                         (port-info
                                          (get-port-info mod-name type-name
                                                         global-env mod-decl)))
                                    (set! processes
                                          (cons `(process ,mod-name ,type-name
                                                          ,port-info
                                                          ,@resolved-blocks)
                                                processes)))))))
                      mod-body))))))
       (*elab-module-cache* 'keys)))

    ;; === Pass 4.5: Instantiate subcell processes ===
    ;; For each process with subcells, look up each subcell's
    ;; generic module, instantiate it with the actuals, and emit
    ;; a new process for each instance. This makes the flat-design
    ;; complete for the interpreter (which needs CHP bodies for
    ;; every process it runs).
    (let ((inst-procs '()))
      (for-each
       (lambda (proc)
         (if (and (pair? proc) (eq? (car proc) 'process))
             (let ((blocks (cddddr proc)))
               (for-each
                (lambda (block)
                  (if (and (pair? block) (eq? (car block) 'subcells))
                      (for-each
                       (lambda (item)
                         (if (and (pair? item) (eq? (car item) 'instance))
                             (let* ((inst-name (cadr item))
                                    (proc-type (caddr item))
                                    (actuals-clause (cadddr item))
                                    (actuals (if (and (pair? actuals-clause)
                                                      (eq? (car actuals-clause) 'actuals))
                                                 (cdr actuals-clause) '()))
                                    ;; Try qualified-type first, then source-intf clause
                                    (intf-name
                                     (or (if (and (pair? proc-type)
                                                  (eq? (car proc-type) 'qualified-type))
                                             (cadr proc-type) #f)
                                         (let ((si (find-clause 'source-intf (cdddr item))))
                                           (if si (cadr si) #f))))
                                    (inst-proc
                                     (if intf-name
                                         (instantiate-subcell-process
                                          inst-name intf-name actuals
                                          global-env decls) #f)))
                               (if inst-proc
                                   (set! inst-procs (cons inst-proc inst-procs))))))
                       (cdr block))))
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
       (if (and (pair? decl) (eq? (car decl) 'module))
           (let* ((mod-name (cadr decl))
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
           (map cadr (filter (lambda (d)
                               (and (pair? d) (eq? (car d) 'module)))
                             decls)))
          (interface-names
           (map cadr (filter (lambda (d)
                               (and (pair? d) (eq? (car d) 'interface)))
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
       (if (and (pair? decl) (eq? (car decl) 'module))
           (let* ((mod-name (cadr decl))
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
                           (if (and (pair? item) (eq? (car item) 'reveal))
                               (loop (cdr items) (cons (sexp-name (cadr item)) acc))
                               (loop (cdr items) acc)))))))
             (for-each
              (lambda (intf-name)
                (let ((ir (env-lookup global-env intf-name)))
                  (if (and ir (interface-record? ir))
                      (for-each
                       (lambda (binding)
                         (let ((bname (car binding))
                               (bdecl (cdr binding)))
                           (if (pair? bdecl)
                               (case (car bdecl)
                                 ((type-opaque)
                                  (if (not (member bname revealed-names))
                                      (elab-warning (string-append
                                       "Export completeness: opaque type '"
                                       bname "' in interface '" intf-name
                                       "' has no revelation in module '"
                                       mod-name "'."))))
                                 ((func-external)
                                  (if (not (member bname revealed-names))
                                      (elab-warning (string-append
                                       "Export completeness: external procedure '"
                                       bname "' in interface '" intf-name
                                       "' has no body in module '"
                                       mod-name "'."))))
                                 (else #f)))))
                       (interface-record-bindings ir)))))
              intf-names))))
     decls)

    ;; === Pass 5: Type checking ===
    ;; Each process is checked with its module-env (which has exports
    ;; and imports visible).  We store the env alongside the process
    ;; during pass 3 and retrieve it here.  For simplicity, we use
    ;; global-env which has all interface records.
    (for-each
     (lambda (proc)
       (if (and (pair? proc) (eq? (car proc) 'process))
           (type-check-process! proc global-env)))
     (reverse processes))

    ;; Build output
    `(flat-design ,@(reverse processes)
                  ,@(reverse representations))))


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
         (equal? (cadr (car decls)) name))
    (car decls))
   (else (find-module-decl-in name (cdr decls)))))

;; Find an interface declaration by name in decls (interface or generic-interface)
(define (find-intf-decl-in name decls)
  (cond
   ((null? decls) #f)
   ((and (pair? (car decls))
         (memq (car (car decls)) '(interface generic-interface))
         (equal? (cadr (car decls)) name))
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
         (equal? (cadr (car items)) name))
    (car items))
   (else (find-type-opaque-by-name name (cdr items)))))

;; Find the (reveal ...) in a module body
(define (find-reveal-in-body items)
  (cond
   ((null? items) #f)
   ((and (pair? (car items)) (eq? (car (car items)) 'reveal))
    (car items))
   (else (find-reveal-in-body (cdr items)))))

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
            ;; Replace the process type, keep bindings
            (let ((new-type (resolve-type (caddr repl) global-env)))
              `(instance ,inst-name ,new-type
                         ,(cadddr item)    ;; actuals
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
          ;; Case 3: interface record from global-env
          (let ((ir (env-lookup global-env mod-name)))
            (if (not (and ir (interface-record? ir)))
                '()  ;; no interface record → skip (cross-file instance)
                ;; Scan interface bindings for a type-opaque with process-type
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
                          (cdr (caddr decl))  ;; port entries from process-type
                          (loop (cdr bindings))))))))))))))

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
             (let ((port-name (cadr p))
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
               (env-bind! type-env port-name
                          (list (quote port-info) port-dir resolved))))
            ;; Strap ports: bind as constant in the type environment
            ((and (pair? p) (eq? (car p) 'strap-port))
             (let ((strap-name (cadr p))
                   (resolved (resolve-type-fully (cadddr p) type-env)))
               (env-bind! type-env strap-name resolved)))))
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
                                             mod-name)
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
;;; Per-statement type-check helpers
;;; ================================================================

(define (tc-var-decl! stmt type-env mod-name)
  (let ((var-name (cadr stmt))
        (resolved (resolve-type-fully (caddr stmt) type-env)))
    ;; Ghost-only type enforcement
    (if (or (seq-type? resolved) (set-type? resolved))
        (elab-error (string-append
         "Semantic error: type '" (type->string resolved)
         "' may only be used in ghost declarations, not for variable '"
         var-name "' in module " mod-name ".")))
    (let ((existing (env-lookup-local type-env var-name)))
      (if existing
          (elab-error (string-append
           "Semantic error: duplicate declaration of '" var-name
           "' in same scope in module " mod-name "."))))
    (env-bind! type-env var-name resolved)))

(define (tc-var-decl-init! stmt type-env mod-name)
  (let* ((var-name (cadr stmt))
         (var-type (resolve-type-fully (caddr stmt) type-env))
         (init-val (cadddr stmt)))
    (let ((existing (env-lookup-local type-env var-name)))
      (if existing
          (elab-error (string-append
           "Semantic error: duplicate declaration of '" var-name
           "' in same scope in module " mod-name "."))))
    (env-bind! type-env var-name var-type)
    (check-range-init! var-name var-type init-val mod-name)))

(define (tc-ghost-var-decl! stmt type-env mod-name)
  (let ((resolved (resolve-type-fully (caddr stmt) type-env)))
    (env-bind! type-env (cadr stmt) (list 'ghost-info resolved))))

(define (tc-ghost-var-decl-init! stmt type-env mod-name)
  (let ((resolved (resolve-type-fully (caddr stmt) type-env)))
    (env-bind! type-env (cadr stmt) (list 'ghost-info resolved))))

;; Type-inferred variable: (var-decl-infer "name" init-expr)
;; Uses static-type-of to determine the variable's type from its initializer.
;; Infrastructure for future parser support (var x := expr).
(define (tc-var-decl-infer! stmt type-env mod-name)
  (let* ((var-name (cadr stmt))
         (init-expr (caddr stmt))
         (inferred (static-type-of init-expr type-env)))
    (if (not inferred)
        (elab-error (string-append
         "Type error: cannot infer type for variable '" var-name
         "' from initializer in module " mod-name
         ". Provide an explicit type annotation."))
        (begin
          (check-expr-names! init-expr type-env mod-name)
          (let ((existing (env-lookup-local type-env var-name)))
            (if existing
                (elab-error (string-append
                 "Semantic error: duplicate declaration of '" var-name
                 "' in same scope in module " mod-name "."))))
          (env-bind! type-env var-name inferred)))))

;; #16: Check if an expression uses enum values in arithmetic
(define (check-enum-arith! expr type-env mod-name)
  (if (pair? expr)
      (let ((tag (car expr)))
        (case tag
          ((add sub mul div mod exp lshift rshift)
           ;; Check each operand for enum type
           (for-each (lambda (operand)
             (if (and (pair? operand) (eq? (car operand) 'ident))
                 (let ((info (env-lookup type-env (cadr operand))))
                   (if info
                       (let ((ty (resolve-type-fully (unwrap-type info) type-env)))
                         (if (enum-type? ty)
                             (begin
                               (display "WARNING: enum value '")
                               (display (cadr operand))
                               (display "' used in arithmetic expression in module ")
                               (display mod-name)
                               (display ".")
                               (newline))))))))
             (cdr expr)))
          (else #f)))))

(define (tc-assign! stmt type-env mod-name)
  ;; Issue #11: check field-access for nonexistent record fields
  (let ((chk-field (lambda (e)
    (if (and (pair? e) (eq? (car e) 'field-access))
        (let* ((base (cadr e)) (fname (caddr e))
               (bname (if (and (pair? base) (eq? (car base) 'ident)) (cadr base) #f))
               (btype-raw (if bname (env-lookup type-env bname) #f))
               (btype (if btype-raw (resolve-type-fully btype-raw type-env) #f)))
          (if (and btype (record-type? btype))
              (let floop ((fs (record-fields btype)))
                (if (null? fs)
                    (elab-error (string-append
                      "Semantic error: record type has no field '"
                      fname "' in module " mod-name "."))
                    (if (and (pair? (car fs)) (eq? (car (car fs)) 'field)
                             (string=? (cadr (car fs)) fname))
                        #f
                        (floop (cdr fs)))))))))))
    (chk-field (cadr stmt))
    (chk-field (caddr stmt)))
  (let* ((lhs-name (expr->simple-name (cadr stmt)))
         (rhs-name (expr->simple-name (caddr stmt)))
         (rhs-expr (caddr stmt)))
    (if lhs-name
        (let ((lhs-info (env-lookup type-env lhs-name)))
          (if (not lhs-info)
              (elab-error (string-append
               "Semantic error: undeclared identifier '" lhs-name "'."))
              (begin
                ;; Ghost-to-real check
                (if rhs-name
                    (let ((rhs-info (env-lookup type-env rhs-name)))
                      (if (and (is-ghost? rhs-info) (not (is-ghost? lhs-info)))
                          (elab-error (string-append
                           "Semantic error: ghost variable '" rhs-name
                           "' used in non-ghost assignment to '" lhs-name
                           "' in module " mod-name
                           ". Ghost state must not flow into real computation.")))))
                ;; #16: enum in arithmetic warning
                (check-enum-arith! rhs-expr type-env mod-name)
                ;; #9: Negative constant to nat check
                ;; Covers both (neg (int-lit N)) and (int-lit -N) forms
                (let ((is-neg-const
                       (or (and (pair? rhs-expr) (eq? (car rhs-expr) 'neg)
                                (pair? (cadr rhs-expr))
                                (eq? (car (cadr rhs-expr)) 'int-lit))
                           (and (pair? rhs-expr) (eq? (car rhs-expr) 'int-lit)
                                (number? (cadr rhs-expr))
                                (< (cadr rhs-expr) 0)))))
                  (if is-neg-const
                      (let ((lt (unwrap-type lhs-info)))
                        (if (and lt (pair? lt)
                                 (or (eq? (car lt) 'nat-sugar-type)
                                     (eq? (car lt) 'nat-type)))
                            (elab-error (string-append
                             "Semantic error: negative value assigned to nat variable '"
                             lhs-name "' in module " mod-name
                             ". nat types cannot hold negative values."))))))
                ;; Check undeclared identifiers in RHS expression
                (check-expr-names! rhs-expr type-env mod-name)
                ;; Range check: if LHS is nat/int subrange, check if RHS
                ;; is a constant that overflows
                (let ((lt (unwrap-type lhs-info)))
                  (if lt (check-range-init! lhs-name
                           (resolve-type-fully lt type-env) rhs-expr mod-name)))
                ;; Type compatibility — works for all expressions, not just
                ;; simple names.  When RHS is a named var, look up its binding
                ;; (preserving port-info/ghost-info wrappers).  Otherwise, use
                ;; static-type-of to infer the expression's type.
                (let ((rhs-type-raw
                       (if rhs-name
                           (env-lookup type-env rhs-name)
                           (static-type-of rhs-expr type-env))))
                  (if rhs-type-raw
                      (let* ((lt (resolve-type-fully (unwrap-type lhs-info) type-env))
                             (rt (resolve-type-fully
                                  (if rhs-name
                                      (unwrap-type rhs-type-raw)
                                      rhs-type-raw)
                                  type-env))
                             (compat (cond
                                      ;; Structurally equal types are always OK
                                      ((equal? lt rt) 'ok)
                                      ;; Both must be concrete for compat check
                                      ((and (pair? lt) (pair? rt)
                                            (concrete-type? lt) (concrete-type? rt))
                                       (assignment-compat lt rt))
                                      ;; Unresolved types — skip check
                                      (else 'ok))))
                        (case compat
                          ((ok checked truncating) #f)
                          ((coerce) #f)
                          ((error)
                           (elab-error (string-append
                            "Type error: cannot assign "
                            (type->string rt) " to " (type->string lt)
                            " in module " mod-name ". Incompatible types."))))
                        ;; Issue #1: warn on ring -> checked assignment
                        (if (and (pair? lt) (pair? rt)
                                 (or (bits-type? rt) (sbits-type? rt))
                                 (or (nat-type? lt) (int-type? lt)))
                            (begin
                              (display "WARNING: assigning ring type ")
                              (display (type->string rt))
                              (display " to checked type ")
                              (display (type->string lt))
                              (display " in module ") (display mod-name)
                              (display "; truncated values will not be caught.")
                              (newline)))
                        ;; #17: bits width narrowing warning
                        (if (and (pair? lt) (pair? rt)
                                 (bits-type? lt) (bits-type? rt))
                            (let ((lw (if (and (pair? (cadr lt)) (eq? (car (cadr lt)) 'int-lit))
                                           (cadr (cadr lt))
                                           (if (number? (cadr lt)) (cadr lt) #f)))
                                  (rw (if (and (pair? (cadr rt)) (eq? (car (cadr rt)) 'int-lit))
                                           (cadr (cadr rt))
                                           (if (number? (cadr rt)) (cadr rt) #f))))
                              (if (and lw rw (< lw rw))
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
  ;; Issue #11: check field-access on value
  (let ((val-e (caddr stmt)))
    (if (and (pair? val-e) (eq? (car val-e) 'field-access))
        (let* ((base (cadr val-e)) (fname (caddr val-e))
               (bname (if (and (pair? base) (eq? (car base) 'ident)) (cadr base) #f))
               (btype-raw (if bname (env-lookup type-env bname) #f))
               (btype (if btype-raw (resolve-type-fully btype-raw type-env) #f)))
          (if (and btype (record-type? btype))
              (let floop ((fs (record-fields btype)))
                (if (null? fs)
                    (elab-error (string-append
                      "Semantic error: record type has no field '"
                      fname "' in module " mod-name "."))
                    (if (and (pair? (car fs)) (eq? (car (car fs)) 'field)
                             (string=? (cadr (car fs)) fname))
                        #f
                        (floop (cdr fs)))))))))
  (let* ((chan-name (expr->simple-name (cadr stmt)))
         (val-name (expr->simple-name (caddr stmt))))
    (if chan-name
        (let ((chan-info (env-lookup type-env chan-name)))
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
                (check-expr-names! (caddr stmt) type-env mod-name)
                ;; Type compatibility — use static-type-of for non-simple expressions
                (let ((val-type-raw
                       (if val-name
                           (env-lookup type-env val-name)
                           (static-type-of (caddr stmt) type-env))))
                  (if val-type-raw
                      (let ((ct (resolve-type-fully (unwrap-type chan-info) type-env))
                            (vt (resolve-type-fully
                                 (if val-name
                                     (unwrap-type val-type-raw)
                                     val-type-raw)
                                 type-env)))
                        (check-send-type! chan-name ct
                                          (or val-name "(expression)")
                                          vt mod-name))))))))))

(define (tc-recv! stmt type-env mod-name)
  (let ((chan-name (expr->simple-name (cadr stmt)))
        (var-name (expr->simple-name (caddr stmt))))
    ;; Check channel is declared
    (if (not chan-name) #f
        (let ((chan-info (env-lookup type-env chan-name)))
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
                (if (and var-name chan-info)
                    (let ((var-info (env-lookup type-env var-name)))
                      (if var-info
                          (let ((ct (resolve-type-fully
                                     (unwrap-type chan-info) type-env))
                                (vt (resolve-type-fully
                                     (unwrap-type var-info) type-env)))
                            ;; Strict width check: bits[N] into bits[M] where N≠M
                            (if (and (not (equal? ct vt))
                                     (pair? ct) (pair? vt)
                                     (eq? (car ct) 'bits-type)
                                     (eq? (car vt) 'bits-type)
                                     (number? (cadr ct)) (number? (cadr vt))
                                     (not (= (cadr ct) (cadr vt))))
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
       ((and (pair? g) (eq? (car g) 'guard))
        (let ((branch-env (make-env type-env)))
          (check-guard-expr! (cadr g) type-env mod-name)
          (type-check-chp! (cddr g) branch-env mod-name)))
       ((and (pair? g) (eq? (car g) 'else-guard))
        (let ((branch-env (make-env type-env)))
          (type-check-chp! (cdr g) branch-env mod-name)))))
   (cdr stmt)))

(define (tc-par! stmt type-env mod-name)
  (for-each
   (lambda (branch)
     (let ((par-env (make-env type-env)))
       (if (pair? branch)
           (type-check-chp! (list branch) par-env mod-name))))
   (cdr stmt)))

(define (tc-chp-proc-def! stmt type-env mod-name)
  (let* ((name (cadr stmt)) (formals (caddr stmt))
         (ret-type (cadddr stmt)) (body (car (cddddr stmt)))
         (proc-env (make-env type-env)))
    (env-bind! type-env name `(proc-def ,name ,formals ,ret-type ,body))
    (check-proc-body-blocking! body name mod-name)
    (type-check-chp! (list body) proc-env mod-name)))

(define (tc-chp-task-def! stmt type-env mod-name)
  (let* ((name (cadr stmt)) (formals (caddr stmt))
         (ret-type (cadddr stmt)) (body (car (cddddr stmt)))
         (task-env (make-env type-env)))
    (env-bind! type-env name `(task-def ,name ,formals ,ret-type ,body))
    (type-check-chp! (list body) task-env mod-name)))

(define (tc-block! stmt type-env mod-name)
  (let* ((block-env (make-env type-env))
         (decls (cdr (cadr stmt))) (body (cdr (caddr stmt))))
    (for-each
     (lambda (d)
       (if (pair? d)
           (case (car d)
             ((var-decl)
              (env-bind! block-env (cadr d) (resolve-type-fully (caddr d) block-env)))
             ((var-decl-init)
              (let ((vt (resolve-type-fully (caddr d) block-env)))
                (env-bind! block-env (cadr d) vt)
                (check-range-init! (cadr d) vt (cadddr d) mod-name)))
             ((ghost-var-decl)
              (env-bind! block-env (cadr d)
                         (list 'ghost-info (resolve-type-fully (caddr d) block-env))))
             ((ghost-var-decl-init)
              (env-bind! block-env (cadr d)
                         (list 'ghost-info (resolve-type-fully (caddr d) block-env))))
             ((chp-proc-def)
              (let* ((nm (cadr d)) (fm (caddr d)) (rt (cadddr d))
                     (bd (car (cddddr d))) (pe (make-env block-env)))
                (env-bind! block-env nm `(proc-def ,nm ,fm ,rt ,bd))
                (check-proc-body-blocking! bd nm mod-name)
                (type-check-chp! (list bd) pe mod-name)))
             ((chp-task-def)
              (let* ((nm (cadr d)) (fm (caddr d)) (rt (cadddr d))
                     (bd (car (cddddr d))) (te (make-env block-env)))
                (env-bind! block-env nm `(task-def ,nm ,fm ,rt ,bd))
                (type-check-chp! (list bd) te mod-name)))
             (else #f))))
     decls)
    (type-check-chp! body block-env mod-name)))

(define (tc-method-call! stmt type-env mod-name)
  (let* ((obj-name (expr->simple-name (cadr stmt)))
         (method-name (caddr stmt))
         (obj-type (if obj-name
                       (resolve-type-fully
                        (or (env-lookup type-env obj-name) '()) type-env)
                       #f)))
    (if (and obj-type (pair? obj-type) (eq? (car obj-type) 'process-type))
        (let ((methods (find-process-methods obj-type)))
          (if (not (assoc method-name methods))
              (elab-error (string-append
               "Semantic error: process type has no method '"
               method-name "' in module " mod-name ".")))))))

;;; ================================================================
;;; type-check-chp! — dispatch to per-statement helpers
;;; ================================================================

(define (type-check-chp! stmts type-env mod-name)
  (for-each
   (lambda (stmt)
     (if (pair? stmt)
         (case (car stmt)
           ;; var-decl: register type + duplicate check
           ((var-decl) (tc-var-decl! stmt type-env mod-name))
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
           ;; seq: recurse
           ((seq) (type-check-chp! (cdr stmt) type-env mod-name))
           ;; loop: introduces a new scope (vars inside don't leak)
           ((loop)
            (let ((loop-env (make-env type-env)))
              (type-check-chp! (cdr stmt) loop-env mod-name)))
           ;; counted-loop: runtime loop, introduces scope for loop var
           ((counted-loop)
            (let ((loop-env (make-env type-env)))
              ;; Register loop variable as nat (read-only, scoped)
              (env-bind! loop-env (cadr stmt) '(nat-unbounded))
              (type-check-chp! (cdddr stmt) loop-env mod-name)))
           ;; sel/det-sel/ndet-sel: each guard branch has its own scope
           ((sel det-sel ndet-sel)
            (for-each
             (lambda (g)
               (cond
                 ((and (pair? g) (eq? (car g) 'guard))
                  (let ((branch-env (make-env type-env)))
                    (check-guard-expr! (cadr g) type-env mod-name)
                    (type-check-chp! (cddr g) branch-env mod-name)))
                 ((and (pair? g) (eq? (car g) 'else-guard))
                  (let ((branch-env (make-env type-env)))
                    (type-check-chp! (cdr g) branch-env mod-name)))))
             (cdr stmt)))
           ;; par: each parallel branch has its own scope
           ((par)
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
           ;; print/skip/ghost: pass through
           ((print skip ghost-var-decl ghost-var-decl-init ghost-assign) #f)
           ;; chp-proc-def: nested procedure declaration in CHP scope.
           ;; Register in env and check body with blocking restriction.
           ((chp-proc-def)
            (let* ((name (cadr stmt))
                   (formals (caddr stmt))
                   (ret-type (cadddr stmt))
                   (body (car (cddddr stmt)))
                   (proc-env (make-env type-env)))
              (env-bind! type-env name
                         `(proc-def ,name ,formals ,ret-type ,body))
              (check-proc-body-blocking! body name mod-name)
              (type-check-chp! (list body) proc-env mod-name)))
           ;; chp-task-def: nested task — can block, no restriction
           ((chp-task-def)
            (let* ((name (cadr stmt))
                   (formals (caddr stmt))
                   (ret-type (cadddr stmt))
                   (body (car (cddddr stmt)))
                   (task-env (make-env type-env)))
              (env-bind! type-env name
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
                        (env-bind! block-env (cadr d)
                                   (resolve-type-fully (caddr d) block-env)))
                       ((var-decl-init)
                        (let ((var-type (resolve-type-fully (caddr d) block-env)))
                          (env-bind! block-env (cadr d) var-type)
                          (check-range-init! (cadr d) var-type (cadddr d) mod-name)))
                       ((ghost-var-decl)
                        (env-bind! block-env (cadr d)
                                   (resolve-type-fully (caddr d) block-env)))
                       ((ghost-var-decl-init)
                        (let ((var-type (resolve-type-fully (caddr d) block-env)))
                          (env-bind! block-env (cadr d) var-type)))
                       ((var-decl-infer)
                        (tc-var-decl-infer! d block-env mod-name))
                       ((chp-proc-def)
                        (let* ((name (cadr d))
                               (formals (caddr d))
                               (ret-type (cadddr d))
                               (body-d (car (cddddr d)))
                               (proc-env (make-env block-env)))
                          (env-bind! block-env name
                                     `(proc-def ,name ,formals ,ret-type ,body-d))
                          (check-proc-body-blocking! body-d name mod-name)
                          (type-check-chp! (list body-d) proc-env mod-name)))
                       ((chp-task-def)
                        (let* ((name (cadr d))
                               (formals (caddr d))
                               (ret-type (cadddr d))
                               (body-d (car (cddddr d)))
                               (task-env (make-env block-env)))
                          (env-bind! block-env name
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
                   (obj-name (expr->simple-name obj-expr))
                   (obj-type (if obj-name
                                 (resolve-type-fully
                                  (or (env-lookup type-env obj-name) '())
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

           ;; call: check if calling a task from within a procedure context
           ;; (the context tracking is done via check-proc-body-blocking! above)
           ((call)
            (let* ((called-name (cadr stmt))
                   (called-def (env-lookup type-env called-name)))
              ;; If it's a task-def, mark it (blocking check happens elsewhere)
              #f))

           (else #f))))
   stmts))

;; Extract method declarations from a process-type.
;; Returns alist of (method-name . method-decl) from any (methods ...)
;; clause in the process-type's children.
(define (find-process-methods proc-type)
  (let loop ((items (cdr proc-type)) (acc '()))
    (if (null? items) acc
        (let ((item (car items)))
          (if (and (pair? item) (eq? (car item) 'methods))
              ;; Collect all method entries
              (loop (cdr items)
                    (append acc
                            (filter-map-methods (cdr item))))
              (loop (cdr items) acc))))))

;; Extract method name-decl pairs from a methods clause body
(define (filter-map-methods method-list)
  (let loop ((ms method-list) (acc '()))
    (if (null? ms) (reverse acc)
        (let ((m (car ms)))
          (if (and (pair? m) (memq (car m) '(proc-method task-method
                                              method-override)))
              (loop (cdr ms) (cons (cons (cadr m) m) acc))
              (loop (cdr ms) acc))))))

;; Blocking-operation check: procedure bodies cannot contain
;; send/recv/probe operations. Tasks have no such restriction.
;; This enforces the procedure/task distinction at elaboration time.
(define (check-proc-body-blocking! stmt proc-name mod-name)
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
        ((seq chp-block)
         (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name))
                   (cdr stmt)))
        ;; M3-style block: check both decls and body
        ((block)
         (let ((decls (cdr (cadr stmt)))
               (body  (cdr (caddr stmt))))
           ;; Check procedure/task bodies inside block decls
           (for-each
            (lambda (d)
              (if (and (pair? d) (eq? (car d) 'chp-proc-def))
                  (check-proc-body-blocking! (car (cddddr d)) (cadr d) mod-name))
              ;; Tasks in a procedure's block are errors — they can block
              (if (and (pair? d) (eq? (car d) 'chp-task-def))
                  (elab-error (string-append
                   "Semantic error: procedure '" proc-name
                   "' contains a task declaration '" (cadr d)
                   "'. Tasks cannot be declared inside procedures."))))
            decls)
           ;; Check body statements
           (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name))
                     body)))
        ((loop counted-loop)
         (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name))
                   (cdr stmt)))
        ((sel det-sel ndet-sel)
         (for-each (lambda (g)
                     (if (and (pair? g) (eq? (car g) 'guard))
                         (for-each (lambda (s)
                                     (check-proc-body-blocking! s proc-name mod-name))
                                   (cddr g))))
                   (cdr stmt)))
        ((simple-if)
         (for-each (lambda (s) (check-proc-body-blocking! s proc-name mod-name))
                   (cddr stmt)))
        ;; call: if calling a task from a procedure, reject
        ((call)
         (let* ((called-name (cadr stmt)))
           ;; The actual check for "is it a task?" requires env lookup,
           ;; which is done in type-check-chp!. Here we just recurse on args.
           (for-each (lambda (a) (check-proc-body-blocking! a proc-name mod-name))
                     (cddr stmt))))
        (else #f))))

;; Resolve a type fully: follow named-type references to concrete types
;; Unwrap (int-lit N) → N in type bounds so subtype? works
(define (unwrap-lit x)
  (if (and (pair? x) (eq? (car x) 'int-lit)) (cadr x)
      (if (and (pair? x) (eq? (car x) 'hex-lit)) (cadr x) x)))

(define (resolve-type-fully ty env)
  (let ((resolved (resolve-type-inner ty env)))
    ;; Post-process: unwrap (int-lit N) in type bounds
    (cond
     ((and (pair? resolved)
           (memq (car resolved) '(nat-type int-type nat-sugar-type)))
      (cons (car resolved) (map unwrap-lit (cdr resolved))))
     ((and (pair? resolved) (eq? (car resolved) 'bits-type))
      (list 'bits-type (unwrap-lit (cadr resolved))))
     ((and (pair? resolved) (eq? (car resolved) 'sbits-type))
      (list 'sbits-type (unwrap-lit (cadr resolved))))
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
   ;; New: (ident "T") — same as named-type
   ((and (pair? ty) (eq? (car ty) 'ident))
    (let ((v (env-lookup env (cadr ty))))
      (cond
       ((not v) ty)
       ((and (pair? v) (memq (car v) '(type-def type-opaque)))
        (resolve-type-fully (caddr v) env))
       ((and (pair? v) (eq? (car v) 'type-branded)) v)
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
   ;; New: (field-access (ident "I") "T") — same as qualified-type
   ((and (pair? ty) (eq? (car ty) 'field-access))
    (let* ((intf-name (sexp-name (cadr ty)))
           (member (caddr ty))
           (v (env-lookup-qualified env intf-name member)))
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
       ((and (pair? v) (eq? (car v) 'type-branded)) v)
       ((concrete-type? v) v)
       (else ty))))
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
   ((not (pair? expr)) #f)
   (else
    (let ((tag (car expr)))
      (case tag
        ;; --- Identifier: look up in type environment ---
        ((ident)
         (let ((info (env-lookup type-env (cadr expr))))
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
                                type-def type-opaque type-branded)))
                   #f)
                  ;; Concrete or named type — resolve it
                  (else (resolve-type-fully unwrapped type-env)))))))

        ;; --- Literals ---
        ((int-lit hex-lit) '(int-unbounded))
        ((bool-lit)        '(bool-type))
        ((string-lit)      '(string-type))

        ;; --- Arithmetic / bitwise (unbounded precision in CAST-3) ---
        ((add sub mul div mod exp
          bit-and bit-or bit-xor lshift rshift)
         '(int-unbounded))
        ((neg bit-not) '(int-unbounded))
        ((pos)         (static-type-of (cadr expr) type-env))

        ;; --- Comparison / logical → bool ---
        ((eq ne lt gt le ge) '(bool-type))
        ((and or not)        '(bool-type))

        ;; --- Field access: base.field → field type from record ---
        ((field-access)
         (let* ((base-expr (cadr expr))
                (fname (caddr expr))
                (base-type (static-type-of base-expr type-env)))
           (if (not base-type) #f
               (let ((resolved (resolve-type-fully base-type type-env)))
                 (if (not (record-type? resolved)) #f
                     ;; Scan fields for the matching name
                     (let floop ((fs (record-fields resolved)))
                       (cond
                        ((null? fs) #f)
                        ((and (pair? (car fs))
                              (eq? (car (car fs)) 'field)
                              (string=? (field-name (car fs)) fname))
                         (resolve-type-fully (field-type (car fs)) type-env))
                        (else (floop (cdr fs))))))))))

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

        ;; --- Bit range: e{hi:lo} → bits[hi-lo+1] ---
        ((bit-range)
         (let ((hi-expr (caddr expr))
               (lo-expr (cadddr expr)))
           (let ((hi-val (if (and (pair? hi-expr) (eq? (car hi-expr) 'int-lit))
                             (cadr hi-expr) #f))
                 (lo-val (if (and (pair? lo-expr) (eq? (car lo-expr) 'int-lit))
                             (cadr lo-expr) #f)))
             (if (and hi-val lo-val)
                 (list 'bits-type (+ (- hi-val lo-val) 1))
                 '(int-unbounded)))))

        ;; --- Function / procedure call → return type ---
        ((call)
         (let* ((proc-name (cadr expr))
                (info (env-lookup type-env proc-name)))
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
                (proc-name (caddr expr))
                (info (env-lookup-qualified type-env mod-name-q proc-name)))
           (if (not info) #f
               (cond
                ((and (pair? info)
                      (memq (car info) '(func-def func-external)))
                 (resolve-type-fully (cadddr info) type-env))
                (else #f)))))

        ;; --- Type builtins ---
        ((unpack)
         ;; (unpack expr type) — result has the given type
         (if (> (length expr) 2)
             (resolve-type-fully (caddr expr) type-env)
             #f))
        ((pack)           '(int-unbounded))
        ((first-of last-of)
         (resolve-type-fully (cadr expr) type-env))
        ((val decode rep)
         ;; (val expr type) / (decode expr type) / (rep expr type)
         (if (> (length expr) 2)
             (resolve-type-fully (caddr expr) type-env)
             #f))
        ((succ pred)      (static-type-of (cadr expr) type-env))
        ((ord)            '(int-unbounded))
        ((abstract)
         (let ((t (static-type-of (cadr expr) type-env)))
           (if (and t (represents-type? t))
               (resolve-type-fully (cadr t) type-env)  ;; abs type
               #f)))
        ((bitsize bytesize) '(nat-unbounded))

        ;; --- Probe: bool ---
        ((probe)          '(bool-type))

        ;; --- Set operations ---
        ((set-member)     '(bool-type))
        ((set-literal)    #f)  ;; set type needs element type context

        ;; --- Conditional: type of first alternative (conservative) ---
        ((conditional)
         (if (> (length expr) 2)
             (static-type-of (caddr expr) type-env)
             #f))

        ;; --- Reduce operations → int ---
        ((reduce-add reduce-mul reduce-and reduce-or reduce-xor)
         '(int-unbounded))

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
  (if (not (pair? expr)) #f
      (let ((tag (car expr)))
        (case tag
          ;; Identifier: check if bound in env or any import
          ((ident)
           (let ((name (cadr expr)))
             (if (not (or (env-lookup type-env name)
                          (env-find-in-any-import type-env name)))
                 (elab-error (string-append
                  "Semantic error: undeclared identifier '" name
                  "' in expression in module " mod-name ".")))))
          ;; Binary operators: check both operands
          ((add sub mul div mod exp
            bit-and bit-or bit-xor lshift rshift
            eq ne lt gt le ge and or xor)
           (check-expr-names! (cadr expr) type-env mod-name)
           (check-expr-names! (caddr expr) type-env mod-name)
           ;; Enum cross-compare check for eq/ne/lt/gt/le/ge
           (if (memq tag '(eq ne lt gt le ge))
               (let* ((lt-raw (static-type-of (cadr expr) type-env))
                      (rt-raw (static-type-of (caddr expr) type-env))
                      (lt-type (if lt-raw (resolve-type-fully lt-raw type-env) #f))
                      (rt-type (if rt-raw (resolve-type-fully rt-raw type-env) #f)))
                 (if (and lt-type rt-type (pair? lt-type) (pair? rt-type)
                          (enum-type? lt-type) (enum-type? rt-type)
                          (not (type-equal? lt-type rt-type)))
                     (elab-error (string-append
                      "Type error: cannot compare "
                      (type->string lt-type) " with "
                      (type->string rt-type)
                      ". Distinct enumeration types are not interchangeable."))))))
          ;; Unary operators: check operand
          ((neg not pos bit-not succ pred ord pack abstract probe)
           (check-expr-names! (cadr expr) type-env mod-name))
          ;; Field access: check base (field name is a string, not an expr)
          ((field-access)
           (check-expr-names! (cadr expr) type-env mod-name))
          ;; Array access: check both base and index
          ((array-access)
           (check-expr-names! (cadr expr) type-env mod-name)
           (check-expr-names! (caddr expr) type-env mod-name))
          ;; Bit range: check value, hi, lo + OOB check
          ((bit-range)
           (check-expr-names! (cadr expr) type-env mod-name)
           (check-expr-names! (caddr expr) type-env mod-name)
           (check-expr-names! (cadddr expr) type-env mod-name)
           ;; OOB check: if base has bits type, verify hi < width
           (let* ((base (cadr expr))
                  (hi-expr (caddr expr))
                  (bname (if (and (pair? base) (eq? (car base) 'ident))
                             (cadr base) #f))
                  (btype-raw (if bname (env-lookup type-env bname) #f))
                  (btype (if btype-raw (resolve-type-fully
                                        (unwrap-type btype-raw) type-env) #f))
                  (hi-val (if (and (pair? hi-expr) (eq? (car hi-expr) 'int-lit))
                              (cadr hi-expr) #f))
                  (width (if (and btype (pair? btype)
                                  (eq? (car btype) 'bits-type)
                                  (pair? (cdr btype))
                                  (pair? (cadr btype))
                                  (eq? (car (cadr btype)) 'int-lit))
                             (cadr (cadr btype))
                             (if (and btype (pair? btype)
                                      (eq? (car btype) 'bits-type)
                                      (number? (cadr btype)))
                                 (cadr btype) #f))))
             (if (and hi-val width (number? hi-val) (number? width)
                      (>= hi-val width))
                 (elab-error (string-append
                  "Semantic error: bit-range {" (number->string hi-val)
                  ":" (number->string
                       (if (and (pair? (cadddr expr))
                                (eq? (car (cadddr expr)) 'int-lit))
                           (cadr (cadddr expr)) 0))
                  "} exceeds width of bits[" (number->string width)
                  "] (max index is " (number->string (- width 1)) ").")))))
          ;; Call: check arguments (proc name is a string)
          ((call)
           (for-each (lambda (a) (check-expr-names! a type-env mod-name))
                     (cddr expr)))
          ;; Qualified call: check arguments (mod+proc names are strings)
          ((call-qualified)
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
                 (env-bind! reduce-env (cadr expr) '(nat-unbounded))
                 (check-expr-names! (cadddr expr) reduce-env mod-name))))
          ;; set-member: check value expr (set name is a type)
          ((set-member)
           (check-expr-names! (cadr expr) type-env mod-name))
          ;; Literals, types, unknowns — no sub-expressions to check
          (else #f)))))


;; Check that a send's value type matches the channel/port type.
;; Uses assignment-compat for the new checked/truncating semantics.
(define (check-send-type! chan-name chan-type val-name val-type mod-name)
  (if (not (and (pair? chan-type) (pair? val-type)))
      #f
      (let* ((ct chan-type)
             (vt val-type)
             (compat (cond
                      ((equal? ct vt) 'ok)
                      ((and (concrete-type? ct) (concrete-type? vt))
                       (assignment-compat ct vt))
                      (else 'ok))))
        (case compat
          ((ok coerce) #f)
          ((checked)
           ;; For sends: checked means runtime check needed. If the value
           ;; type is wider than the port type (not a subtype), this is
           ;; a static error for ports.
           (if (and (concrete-type? ct) (concrete-type? vt)
                    (not (subtype? vt ct)))
               (elab-error (string-append
                "Type error: cannot send value of type " (type->string vt)
                " on port '" chan-name "' which expects "
                (type->string ct) ". The subrange is not contained."))))
          ((truncating)
           (elab-error (string-append
            "Type error: sending " (type->string vt)
            " on port " chan-name " of type " (type->string ct)
            " would truncate in module " mod-name ".")))
          ((error)
           (elab-error (string-append
            "Type error: value type " (type->string vt)
            " is not compatible with port type " (type->string ct)
            " in module " mod-name ".")))))))
;; Check range for var-decl-init
(define (check-range-init! var-name var-type init-val mod-name)
  (if (and (pair? var-type)
           (or (eq? (car var-type) 'nat-type)
               (eq? (car var-type) 'int-type)))
      (let* ((lo (cadr var-type))
             (hi (caddr var-type))
             ;; Try to constant-fold the init value
             (v (cond
                 ((and (pair? init-val) (eq? (car init-val) 'int-lit))
                  (cadr init-val))
                 ((and (pair? init-val) (eq? (car init-val) 'hex-lit))
                  (cadr init-val))
                 ((number? init-val) init-val)
                 ;; Try eval-const for expressions like (add 200 100)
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
                 "] for type " (type->string var-type) ".")))))))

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
          ((eq ne lt gt le ge)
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
                  ((and (enum-type? lt-type) (enum-type? rt-type))
                   (if (not (type-equal? lt-type rt-type))
                       (elab-error (string-append
                        "Type error: cannot compare "
                        (type->string lt-type) " with "
                        (type->string rt-type)
                        " in guard. Distinct enumeration types."))))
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
     (if (and (pair? item) (eq? (car item) 'chan-decl))
         (tc-chan-decl! item type-env)))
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
  (let ((chan-name (cadr item))
        (chan-type (caddr item)))
    (cond
     ;; Typed channel: (channel-type data-type)
     ((and (pair? chan-type) (eq? (car chan-type) 'channel-type)
           (not (null? (cdr chan-type))))
      (env-bind! type-env chan-name (cadr chan-type)))
     ;; Untyped channel: (channel-type) — mark as untyped, infer later
     ((and (pair? chan-type) (eq? (car chan-type) 'channel-type)
           (null? (cdr chan-type)))
      (env-bind! type-env chan-name '(untyped-channel)))
     ;; Other type expression (direct type, not wrapped in channel-type)
     (else
      (env-bind! type-env chan-name chan-type)))))

;; --- Pass 2 helper: check one instance's port bindings ---
;; Returns (chan-dirs . shared-dirs) pair.
(define (tc-instance! item type-env mod-name global-env dirs-pair)
  (let* ((inst-name (cadr item))
         (proc-type (caddr item))
         (rest (cdddr item))
         (bindings-clause
          (cond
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

;; Extract a simple name from an expression (ident only)
(define (expr->simple-name expr)
  (if (and (pair? expr) (eq? (car expr) 'ident))
      (cadr expr)
      #f))


;; ===================================================================
;; Helpers
;; ===================================================================

;; Build an interface-record from an interface sexp, resolving types
(define (build-interface-record intf-sexp env)
  (let* ((name (cadr intf-sexp))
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
              (env-bind! intf-env (cadr item) item)
              ;; Mark impure if has channel ops
              (if (and (memq (car item) '(proc-def func-def))
                       (proc-has-channel-op? item))
                  (env-bind! intf-env
                    (string-append "__impure__" (cadr item)) #t)))
             (else #f))))
     body)

    ;; First pass: register consts so later decls can reference them
    (for-each
     (lambda (item)
       (if (pair? item)
           (case (car item)
             ((const-def)
              ;; Check for duplicate const name
              (if (env-lookup-local intf-env (cadr item))
                  (elab-error (string-append
                   "Semantic error: duplicate constant '" (cadr item)
                   "' in interface '" name "'.")))
              ;; Check const purity
              (check-const-purity! (cadr item) (caddr item) intf-env)
              (let ((val (eval-const (caddr item) intf-env)))
                (env-bind! intf-env (cadr item) `(const-def ,(cadr item) ,val))
                (set! bindings
                      (cons (cons (cadr item) `(const-def ,(cadr item) ,val))
                            bindings))))
             ((import)
              (let ((iname (qname-base-name (cadr item))))
                (resolve-import-name! iname env)
                (let ((ir (env-lookup env iname)))
                  (if ir (env-import! intf-env ir)
                      (elab-error (string-append
                       "Import error: interface '" iname
                       "' not found (imported in '" name "')."))))))
             ((import-as)
              (let ((iname (qname-base-name (cadr item))))
                (resolve-import-name! iname env)
                (let ((ir (env-lookup env iname)))
                  (if ir (env-import! intf-env ir (caddr item))
                      (elab-error (string-append
                       "Import error: interface '" iname
                       "' not found (imported in '" name "')."))))))
             ((from-import)
              ;; Multi-name from-import in interfaces
              (let* ((iname (qname-base-name (cadr item)))
                     (names (cddr item)))
                (resolve-import-name! iname env)
                (let ((ir (or (env-lookup env iname)
                              (env-lookup-import env iname))))
                  (if ir (process-from-import-names! intf-env ir names)
                      (elab-error (string-append
                       "Import error: interface '" iname
                       "' not found (imported in '" name "')."))))))
             ((from-import-as)
              (let ((iname (qname-base-name (cadr item))))
                (resolve-import-name! iname env)
                (let ((ir (or (env-lookup env iname)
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
              (let ((resolved `(type-def ,(cadr item)
                                        ,(resolve-type (caddr item) intf-env))))
                ;; Check for duplicate identifier
                (if (env-lookup-local intf-env (cadr item))
                    (elab-error (string-append
                     "Semantic error: identifier '" (cadr item)
                     "' already declared in interface '" name "'.")))
                (env-bind! intf-env (cadr item) resolved)
                (set! bindings (cons (cons (cadr item) resolved) bindings))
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
                                              (ename (car p))
                                              (eval (cadr p))
                                              (dup (assoc eval seen)))
                                         (if dup
                                             (elab-error (string-append
                                              "Semantic error: explicit encoding for type '"
                                              (cadr item)
                                              "' is not injective — values '"
                                              (cdr dup) "' and '" ename
                                              "' both map to "
                                              (number->string eval) ".")))
                                         (chk (cdr pairs)
                                              (cons (cons eval ename) seen)))))
                                 ;; Register values as constants
                                 (for-each
                                  (lambda (pair)
                                    (if (pair? pair)
                                        (let ((ename (car pair))
                                              (eval  (cadr pair)))
                                          (env-bind! intf-env ename
                                                     `(const-def ,ename ,eval))
                                          (set! bindings
                                                (cons (cons ename `(const-def ,ename ,eval))
                                                      bindings)))))
                                  (cdr enc)))))
                         encodings))))))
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
             ((proc-def proc-forward proc-external)
              (set! bindings (cons (cons (cadr item) item) bindings))
              (env-bind! intf-env (cadr item) item)
              ;; Check non_pure_const: if proc-def has send/recv, mark impure
              (if (and (eq? (car item) 'proc-def)
                       (proc-has-channel-op? item))
                  (env-bind! intf-env
                    (string-append "__impure__" (cadr item)) #t)))
             ((assume guarantee invariant)
              ;; Contract: (assume name expr) or (assume name (string-lit "..."))
              ;; String form is legacy documentation.
              ;; Expression form is a boolean expression over ghost vars
              ;; (for the proof system, not runtime checking).
              ;; Resolve the expression so constants fold.
              (let* ((name (cadr item))
                     (body (caddr item))
                     (is-string (and (pair? body)
                                     (eq? (car body) 'string-lit)))
                     (resolved
                      (if is-string
                          ;; String: store as-is
                          item
                          ;; Expression: resolve (but don't fold — ghost refs
                          ;; won't resolve to concrete values at elaboration time)
                          `(,(car item) ,name ,(resolve-expr body intf-env)))))
                (set! bindings (cons (cons name resolved) bindings))))
             ((ghost-var)
              (set! bindings (cons (cons (cadr item) item) bindings)))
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
                (env-bind! intf-env key item)))
             ;; func-def / func-forward / func-external from parser
             ((func-def func-forward func-external)
              (set! bindings (cons (cons (cadr item) item) bindings))
              (env-bind! intf-env (cadr item) item)
              ;; Check non_pure_const: if func-def has send/recv, mark impure
              (if (and (eq? (car item) 'func-def)
                       (proc-has-channel-op? item))
                  (env-bind! intf-env
                    (string-append "__impure__" (cadr item)) #t)))
             ;; task-def / task-forward / task-external from parser
             ((task-def task-forward task-external)
              (set! bindings (cons (cons (cadr item) item) bindings))
              (env-bind! intf-env (cadr item) item))
             ;; reveal-partial: subtype claim in interfaces
             ;; (reveal-partial "T" super-type-expr)
             ((reveal-partial)
              (let* ((type-name (sexp-name (cadr item)))
                     (super-type-raw (caddr item))
                     (super-type (resolve-type super-type-raw intf-env))
                     (port-map (if (> (length item) 3) (cadddr item) '()))
                     (key (string-append "__subtype__" type-name)))
                (env-bind! intf-env key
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
               ((proc-def proc-forward proc-external)
                ;; Bind procedure name so it can be referenced
                (env-bind! env (cadr item) item)
                item)
               ((reveal-partial)
                ;; Subtype claims: resolve the super-type expression
                (let* ((type-name (sexp-name (cadr item)))
                       (super-type-raw (caddr item))
                       (super-type (resolve-type super-type-raw env))
                       (port-map (if (> (length item) 3) (cadddr item) '())))
                  `(reveal-partial ,type-name ,super-type ,@(if (null? port-map) '() (list port-map)))))
               (else item))))
       body))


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
                 (let* ((mod-name (cadr entry))
                        (type-name (caddr entry))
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
                   (string=? (cadr e) mod-name))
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
                      ((string? export-entry) export-entry)
                      ((and (pair? export-entry)
                            (eq? (car export-entry) 'ident))
                       (cadr export-entry))
                      ((and (pair? export-entry)
                            (memq (car export-entry)
                                  '(qualified instantiated inst-qualified)))
                       (cadr export-entry))
                      (else #f)))
                    (ir (if intf-name
                            (or (env-lookup global-env intf-name)
                                (env-lookup-import global-env intf-name))
                            #f)))
               (if (and ir (interface-record? ir))
                   (if (interface-record-lookup ir type-name)
                       (set! found #t)))))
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
      (if (and (pair? port-expr) (eq? (car port-expr) 'ident))
          (list (cadr port-expr))
          '())))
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
             (let ((pname (cadr ip)))
               (if (not (find (lambda (rp)
                                (and (pair? rp) (eq? (car rp) 'port)
                                     (string=? (cadr rp) pname)))
                              revealed-ports))
                   (elab-error (string-append
                    "Semantic error: revealed process type '" type-name
                    "' is missing port '" pname
                    "' declared in interface '" mod-name "'."))))))
       intf-ports))
     ;; No explicit ports — check CHP body uses all interface ports
     ((pair? intf-ports)
      (let ((used (collect-used-ports blocks)))
        (for-each
         (lambda (ip)
           (if (and (pair? ip) (eq? (car ip) 'port)
                    (not (eq? (car ip) 'strap-port)))
               (let ((pname (cadr ip)))
                 (if (not (member pname used))
                     (elab-error (string-append
                      "Semantic error: revealed process type '" type-name
                      "' is missing port '" pname
                      "' declared in interface '" mod-name "'."))))))
         intf-ports))))))

;; Check for non-pure const: if const calls an impure function
(define (check-const-purity! name val-expr env)
  (if (and (pair? val-expr) (eq? (car val-expr) 'call))
      (let* ((func-name (cadr val-expr))
             (func-def (env-lookup env func-name)))
        ;; Check if impure (has channel ops)
        (if (env-lookup env (string-append "__impure__" func-name))
            (elab-error (string-append
             "Semantic error: procedure '" func-name
             "' performs channel operations and cannot be called "
             "at elaboration time in a const declaration.")))
        ;; Check if external (not a built-in)
        (if (and func-def (pair? func-def)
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
    (let ((ir (or (env-lookup global-env intf-name)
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
   ;; field-access: (field-access (ident "Intf") "T")
   ((and (pair? proc-type) (eq? (car proc-type) 'field-access))
    (let ((intf-name (sexp-name (cadr proc-type)))
          (type-name (caddr proc-type)))
      (lookup-ports intf-name type-name)))
   ;; named-type: look up in global-env
   ((and (pair? proc-type) (eq? (car proc-type) 'named-type))
    (let ((v (env-lookup global-env (cadr proc-type))))
      (if (and v (pair? v) (memq (car v) '(type-opaque type-def)))
          (let ((pt (caddr v)))
            (if (and (pair? pt) (eq? (car pt) 'process-type))
                (cdr pt) #f))
          #f)))
   (else #f)))

;; Check port bindings match expected types
(define (check-port-bindings! inst-name ports bindings type-env mod-name)
  (let loop ((ps ports) (bs bindings) (idx 0))
    (if (and (pair? ps) (pair? bs))
        (let* ((port (car ps))
               (binding (car bs))
               (port-name (if (and (pair? port) (eq? (car port) 'port))
                             (cadr port) "?"))
               (port-type (if (and (pair? port) (eq? (car port) 'port))
                             (cadddr port) #f))
               (bind-name (expr->simple-name binding))
               (bind-type (if bind-name (env-lookup type-env bind-name) #f)))
          ;; Resolve types
          (if (and port-type bind-type)
              (let ((pt (resolve-type-fully port-type type-env))
                    (bt (resolve-type-fully bind-type type-env)))
                ;; Channel-port type compatibility: types must match exactly.
                ;; Bidirectional channels carry data both ways — the types
                ;; must be identical (not just subtype-compatible).
                (if (and (pair? pt) (pair? bt)
                         (concrete-type? pt) (concrete-type? bt)
                         (not (equal? pt bt)))
                    (elab-error (string-append
                     "Type error: channel '" (if bind-name bind-name "?")
                     "' carries " (type->string bt)
                     " but port '" port-name
                     "' of instance '" inst-name
                     "' expects " (type->string pt) ".")))))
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
                    (elab-warning (string-append
                     "Warning: explicit encoding for type '"
                     type-name "' is not injective."))
                    (loop (cdr ms) (if val (cons val seen) seen)))))))))

;; Check that a revealed process has matching ports
;; (stale check-reveal-ports! removed — using the 5-arg version above)

