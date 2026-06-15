; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0
;
; elab-util.scm — Import resolution, file search, name helpers
; Depends on: types.scm, env.scm


;; keep->string: temporary alias marking symbol->string calls that need
;; structural fixes (string surgery, hash-key conversion, dot-scanning).
;; These 19 call sites should be eliminated by fixing the underlying code.
(define keep->string symbol->string)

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
;; hashtable.scm is provided by mscheme's standard library.
;; require-modules is safe to call multiple times (idempotent).
(require-modules "hashtable" "m3")

(define *elab-parsed-files* (make-hash-table 64 Atom.Hash))
(define *elab-loading-files* '())      ;; cycle detection: list of names

;; Module cache: alist mapping module name -> module S-expression.
;; Populated when a file is imported; used by instantiate-subcell-process
;; to find module bodies (reveal clauses) from imported files.
(define *elab-module-cache* (make-string-hash-table 64))

;; Generic instantiation tracking: maps generic-name → list of
;; (inst-name . param-alist) where param-alist is ((name . value) ...).
;; Populated by process-interface-inst! during full application.
;; Used by Pass 3.5 to instantiate generic module bodies.
(define *elab-generic-instances* '())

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
  (set! *elab-parsed-files* (make-hash-table 64 Atom.Hash))
  (set! *elab-loading-files* '())
  (set! *elab-module-cache* (make-string-hash-table 64))
  (set! *elab-generic-instances* '())
  (set! *elab-errors* '()))

;; Map module name to filename: just append .cast3.
;; No case conversion. The file is named after the module.
(define (interface-name->filename name)
  (let ((s (if (symbol? name) (symbol->string name) name)))
    (string-append s ".cast3")))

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
  (let* ((name (if (symbol? name) (symbol->string name) name))
         (snake-file (interface-name->filename name))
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
(define *elab-parse-counter* 0)

(define (parse-cast3-file path)
  (let* ((cmd (string-append *elab-parser-cmd* " " path))
         ;; Use temp directory for parser output — source dir may be read-only.
         ;; Use a per-process counter to avoid collisions within one cast3c run.
         ;; Cross-process uniqueness relies on the OS scheduling — each cast3c
         ;; process gets different counter values since they don't share state.
         (tmpdir (let ((t (Env.Get "TMPDIR")))
                   (if (and (string? t) (> (string-length t) 0)) t "/tmp")))
         ;; Include the imported file's basename in the temp name to
         ;; reduce collision probability across parallel processes.
         (base (let ((chars (string->list path)))
                 (let loop ((cs (reverse chars)) (acc '()))
                   (cond ((null? cs) (list->string acc))
                         ((char=? (car cs) #\/) (list->string acc))
                         (else (loop (cdr cs) (cons (car cs) acc)))))))
         (tmp-path (begin
                     (set! *elab-parse-counter* (+ *elab-parse-counter* 1))
                     (string-append tmpdir "/cast3-elab-"
                                    base "-"
                                    (number->string *elab-parse-counter*)
                                    ".sexp")))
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
;; name: string (the import name used for filesystem search).
(define (resolve-file-import! name global-env)
  ;; Use symbol key for hash table lookups
  (let* ((name-sym (string->symbol name))
         (cached-val (*elab-parsed-files* 'retrieve name-sym)))
    (if (not (eq? cached-val '*hash-table-search-failed*))
        ;; File was already parsed and cached.  Re-register its
        ;; declarations in global-env if the name isn't bound there
        ;; yet (happens when a fresh global-env is created per
        ;; elaborate call but the file cache persists).
        (begin
          (if (not (or (env-lookup global-env name-sym)
                       (env-lookup-import global-env name-sym)))
              (register-file-decls! cached-val global-env name))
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
                            ;; Cache the parsed file under symbol key
                            (*elab-parsed-files* 'add-entry! name-sym sexp)
                            ;; Register all declarations from the file.
                            ;; Keep name on the loading stack during
                            ;; registration so that cyclic imports from
                            ;; this file's dependencies are detected.
                            (register-file-decls! sexp global-env name)
                            ;; NOW remove from loading stack
                            (set! *elab-loading-files*
                                  (filter (lambda (x) (not (string=? x name)))
                                          *elab-loading-files*))
                            #t))))))))))

;; Check whether a declaration name matches the expected import name.
;; A file loaded as "Foo" should only export interfaces/modules named Foo
;; (or generic variants like generic-interface:Foo).  Other top-level
;; interfaces in the same file are silently skipped (#122).
(define (decl-name-matches-import? decl-name import-name)
  (or (not import-name)  ;; no restriction (e.g., initial parse of root file)
      (let ((ds (if (symbol? decl-name) (symbol->string decl-name) decl-name)))
        (string=? ds import-name))))

;; Register all top-level declarations from a parsed file into env.
;; import-name is the name used in the import statement (string or #f
;; for unrestricted registration, e.g., the root file).
(define (register-file-decls! file-sexp global-env . opt-import-name)
  (let ((import-name (if (pair? opt-import-name) (car opt-import-name) #f)))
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
                  (resolve-import-name! (sexp-name (caddr decl)) global-env))
                 ((derived-interface)
                  ;; (derived-interface "MipsArith" (instantiated-type (ident "ArithOps") (actuals ...)))
                  ;; Demand-load the generic source from the instantiated-type
                  (let ((parent-type (caddr decl)))
                    (if (instantiated-type? parent-type)
                        (resolve-import-name! (sexp-name (instantiated-type-base parent-type)) global-env))))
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
        ;; Only register if name matches the import filename (#122).
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (let ((tag (car decl)))
                 (cond
                  ((eq? tag 'generic-interface)
                   (if (decl-name-matches-import? (generic-interface-name decl) import-name)
                       (begin
                         (env-bind! global-env
                                    (cons 'generic-interface (generic-interface-name decl)) decl)
                         (env-bind! global-env (generic-interface-name decl) decl))))
                  ((eq? tag 'generic-module)
                   (if (decl-name-matches-import? (generic-module-name decl) import-name)
                       (begin
                         (env-bind! global-env
                                    (cons 'generic-module (generic-module-name decl)) decl)
                         (env-bind! global-env (generic-module-name decl) decl))))
                  ;; New parser: (interface "Name" (params ...) body...)
                  ;; Treat as generic-interface if it has a (params ...) child
                  ((and (memq tag '(interface module))
                        (pair? (cddr decl))
                        (pair? (caddr decl))
                        (eq? (car (caddr decl)) 'params))
                   (if (decl-name-matches-import? (cadr decl) import-name)
                       (let* ((dkey (cadr decl))
                              (gen-tag (if (eq? tag 'interface)
                                           'generic-interface
                                           'generic-module))
                              ;; Reconstruct as (generic-interface name (params ...) body...)
                              (gen-decl (cons gen-tag (cdr decl))))
                         (env-bind! global-env (cons gen-tag dkey) gen-decl)
                         (env-bind! global-env dkey gen-decl))))
                  (else #f)))))
         (cdr file-sexp))
        ;; Third pass: instantiate generics (interface-inst and
        ;; derived-interface) before processing interfaces, since
        ;; interfaces may import the instantiated names
        ;; (e.g., import MipsArith after
        ;; interface MipsArith = ArithOps(32))
        ;; Only process if the instance name matches import (#122).
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((interface-inst)
                  (if (decl-name-matches-import? (cadr decl) import-name)
                      (process-interface-inst! decl global-env)))
                 ((derived-interface)
                  (if (decl-name-matches-import? (cadr decl) import-name)
                      ;; Convert derived-interface to interface-inst format
                      ;; and process. derived-interface has:
                      ;;   (derived-interface "Name" parent-type-expr body...)
                      ;; where parent-type-expr is (instantiated-type (ident "G") (actuals ...))
                      (let* ((inst-name (cadr decl))
                             (parent (caddr decl))
                             (body (cdddr decl)))
                        (if (instantiated-type? parent)
                            ;; Has actuals: convert to interface-inst
                            (let* ((gen-name (symbol->string (sexp-name (instantiated-type-base parent))))
                                   (actuals-clause (instantiated-type-actuals-clause parent))
                                   (inst-decl `(interface-inst ,inst-name ,gen-name ,actuals-clause)))
                              (process-interface-inst! inst-decl global-env))
                            ;; No actuals: just an alias — register the
                            ;; parent interface under the new name
                            (let ((parent-key (sexp-name parent)))
                              (let ((ir (or (env-lookup global-env parent-key)
                                            (env-lookup-import global-env parent-key))))
                                (if ir
                                    (begin
                                      (env-bind! global-env (sexp-name inst-name) ir)
                                      (env-import! global-env ir)))))))))
                 (else #f))))
         (cdr file-sexp))
        ;; Fourth pass: register interfaces and modules.
        ;; Only register declarations whose name matches the import name
        ;; (#122: one interface per file, filename matches).
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((interface)
                  (if (decl-name-matches-import? (interface-name decl) import-name)
                      (let ((ir (build-interface-record decl global-env)))
                        (env-bind! global-env (sexp-name (interface-name decl)) ir)
                        (env-import! global-env ir))))
                 ((module)
                  (if (decl-name-matches-import? (module-name decl) import-name)
                      (let ((mod-name (symbol->string (sexp-name (module-name decl)))))
                        (*elab-module-cache* 'add-entry! mod-name decl))))
                 (else #f))))
         (cdr file-sexp))))))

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
                (let ((arg-name (sexp-name (cadr a)))
                      (arg-val (eval-const (caddr a) env)))
                  (let find ((fs formals) (i 0))
                    (if (null? fs)
                        (elab-error (string-append
                         "named argument: no parameter named '"
                         (symbol->string arg-name) "'"))
                        (if (eq? (sexp-name (cadr (car fs))) arg-name)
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
  (let* ((inst-name (symbol->string (sexp-name (cadr decl))))
         ;; Handle both formats:
         ;;   (interface-inst "name" "gen" (actuals ...))  — 4 elements
         ;;   (interface-inst "name" (instantiated-type (ident "gen") (actuals ...))) — 3 elements
         (third (caddr decl))
         (gen-name (if (instantiated-type? third)
                       (symbol->string (sexp-name (instantiated-type-base third)))
                       (symbol->string (sexp-name third))))
         (actuals-clause (if (instantiated-type? third)
                             (instantiated-type-actuals-clause third)
                             (cadddr decl)))
         (raw-actuals (if (and (pair? actuals-clause) (eq? (car actuals-clause) 'actuals))
                          (cdr actuals-clause)
                          (if (pair? actuals-clause) (list actuals-clause) '())))
         (gen-key (if (string? gen-name) (string->symbol gen-name) gen-name))
         (gen-intf-key (cons 'generic-interface gen-key))
         (generic (or (env-lookup global-env gen-intf-key)
                      (env-lookup global-env gen-key)
                      ;; Demand-load if not found
                      (begin
                        (resolve-import-name! gen-name global-env)
                        (or (env-lookup global-env gen-intf-key)
                            (env-lookup global-env gen-key))))))
    (if (not generic)
        (display (string-append "elaborate: generic not found for inst: "
                                gen-name NL-elab))
        (let* ((params-clause (generic-interface-params-clause generic))
               (formals (cdr params-clause))
               (n-formals (length formals))
               (n-actuals (length raw-actuals))
               ;; Demand-load each actual that names an interface
               (_load-actuals
                (for-each
                 (lambda (a)
                   (if (and (pair? a) (id? a))
                       (resolve-import-name!
                        (symbol->string (id-name a)) global-env)))
                 raw-actuals))
               (evaled-actuals (resolve-named-actuals raw-actuals formals
                                                       global-env))
               (subst-env (make-env global-env)))

          ;; Check: wrong number of generic parameters — abort if mismatch
          (if (not (= n-actuals n-formals))
              (elab-error (string-append
               "Semantic error: generic '" gen-name "' expects "
               (number->string n-formals)
               " parameter(s) but got "
               (number->string n-actuals) "."))

          ;; -- else: n-actuals = n-formals, proceed --
          (begin

          ;; Check: duplicate parameter names in generic definition
          (let dup-loop ((fs formals) (seen '()))
            (if (pair? fs)
                (let ((pname (sexp-name (cadr (car fs)))))
                  (if (memq pname seen)
                      (elab-error (string-append
                       "Semantic error: duplicate parameter name '"
                       (symbol->string pname) "' in generic '" gen-name "'.")))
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
                       (let ((name (sexp-name (cadr formal))))
                         (env-bind! subst-env name actual))))
                 bound-formals evaled-actuals)
                (let* ((body (generic-interface-body generic))
                       (resolved-body (resolve-generic-body body subst-env))
                       (curried (apply make-generic-interface inst-name
                                  (cons 'params remaining-formals)
                                  resolved-body)))
                  (env-bind! global-env inst-name curried)
                  (env-bind! global-env
                             (string-append "generic-interface:" inst-name) curried)))
              ;; Full application: bind all params, with kind checking
              (begin
                (for-each
                 (lambda (formal actual)
                   (if actual
                       (let ((kind (car formal))
                             (name (sexp-name (cadr formal))))
                         (case kind
                           ((param-interface)
                            ;; Check: value where interface expected
                            (if (number? actual)
                                (elab-error (string-append
                                 "Semantic error: generic parameter '" (symbol->string name)
                                 "' expects an interface but got value "
                                 (number->string actual) ".")))
                            (if (interface-record? actual)
                                (env-import! subst-env actual name)
                                (let ((ir (env-lookup global-env
                                          (sexp-name actual))))
                                  (if (and ir (interface-record? ir))
                                      (env-import! subst-env ir name)
                                      (env-bind! subst-env name actual)))))
                           (else
                            ;; Check: interface where value expected
                            (if (interface-record? actual)
                                (elab-error (string-append
                                 "Semantic error: generic parameter '" (symbol->string name)
                                 "' expects a value but got interface '"
                                 (interface-record-name actual) "'.")))
                            (env-bind! subst-env name actual))))))
                 formals evaled-actuals)
                (let* ((body (generic-interface-body generic))
                       (resolved-body (resolve-generic-body body subst-env))
                       (inst-sexp `(interface ,inst-name ,@resolved-body))
                       (ir (build-interface-record inst-sexp global-env)))
                  (env-bind! global-env inst-name ir)
                  (env-import! global-env ir)
                  ;; Record the generic instantiation for Pass 3.5 module
                  ;; body substitution. Build param-alist from formals+actuals.
                  (let ((param-alist
                         (let loop ((fs formals) (as evaled-actuals) (acc '()))
                           (if (null? fs) (reverse acc)
                               (loop (cdr fs) (cdr as)
                                     (cons (cons (symbol->string (cadr (car fs))) (car as))
                                           acc))))))
                    (set! *elab-generic-instances*
                          (cons (list (if (string? gen-name)
                                         (string->symbol gen-name)
                                         gen-name)
                                      inst-name param-alist)
                                *elab-generic-instances*))))))))))))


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

;; Extract a symbol name from any name form:
;;   Foo                                → Foo (bare symbol)
;;   "Foo"                              → Foo (string → symbol)
;;   (id Foo)                           → Foo
;;   (member-access (id I) T)           → I   (base name)
;;   (named-type Foo)                   → Foo
;; Names from the parser are always symbols.
;; Returns a SYMBOL.  Use (symbol->string (sexp-name x)) when a
;; string is needed (e.g., error messages).
(define (sexp-name x)
  (cond
   ((symbol? x) x)
   ((string? x) (string->symbol x))
   ((and (pair? x) (eq? (car x) 'id))
    (cadr x))
   ((and (pair? x) (eq? (car x) 'member-access))
    (sexp-name (cadr x)))
   ((and (pair? x) (memq (car x)
     '(named-type qualified-type qualified instantiated inst-qualified)))
    (cadr x))
   (else (string->symbol ""))))

(define (qname-base-name qname)
  (cond
   ((symbol? qname) qname)
   ((string? qname) (string->symbol qname))
   ((and (pair? qname) (eq? (car qname) 'id))
    (cadr qname))
   ((and (pair? qname) (eq? (car qname) 'member-access))
    (sexp-name (cadr qname)))
   ((and (pair? qname)
         (memq (car qname) '(qualified instantiated inst-qualified)))
    (cadr qname))
   (else '#f)))

