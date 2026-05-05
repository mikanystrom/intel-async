;; cast3c-driver.scm — CHP-3 to Modula-3 compiler driver
;;
;; This file is loaded at runtime by setup.scm (not compiled into the
;; binary).  It provides:
;;
;; NOTE: This file overrides m3-frame-variables from codegen-m3.scm
;; to include proc-call VAR argument variables as Frame fields.
;; The compiled codegen-m3.scm can't be easily updated (scheme
;; compiler caching), so the override is done here.
;;
;;   - cast3c-init-globals!       Initialize cspc global state
;;   - cast3c-build-cellinfo      Build cspc cellinfo from CHP-3 ports
;;   - cast3c-type-bit-width      Extract bit width from a CHP-3 type
;;   - cast3c-extract-process     Extract process info from S-expression
;;   - cast3c-compile-sexp!       Main compilation flow (steps 0-9)
;;   - cast3c-compile-file!       Compile from pre-parsed S-expression file
;;   - cast3c-compile-cast3!      Compile from .cast3 source (via cast3fe)
;;   - cast3c-compile!            Compile by process name (.sexp lookup)
;;   - cast3c-compile-design!     Multi-process design compilation
;;
;; The cast3c-specific modules (adapter, records, rangecheck, procedures,
;; tasks, topology) are compiled into the binary and already registered.
;; The cspc infrastructure (40+ pass files) is loaded by setup.scm.


;; ===================================================================
;; 1. Initialize cspc global state for a CHP-3 process
;; ===================================================================

(define (cast3c-init-globals! proc-name)
  ;; Process identity
  (set! *the-prog-name* proc-name)
  (set! *the-proc-type-name* proc-name)

  ;; Preserve *the-func-tbl* and *the-struct-tbl* across compilation
  ;; units — procedure skeletons and task definitions must survive.
  ;; Only initialize if not yet set up (still #f from setup.scm).
  (if (not *the-func-tbl*)
      (begin
        (set! *the-funcs* '())
        (set! *the-func-tbl* (make-object-hash-table
                               (lambda (x) (if (pair? x) (cadr x) ""))
                               '()))))
  (if (not *the-struct-tbl*)
      (begin
        (set! *the-structs* '())
        (set! *the-struct-tbl* (make-object-hash-table
                                 (lambda (x) (if (pair? x) (cadr x) ""))
                                 '()))))

  ;; No global initialization code (CHP-3 vars are initialized inline)
  (set! *the-inits* '(sequence))
  (set! *the-initvars* '())

  ;; Clear analysis tables
  (set! *the-globals* (make-hash-table 16 atom-hash))
  (set! *the-struct-decls* '())

  ;; Stage tracking
  (set! *stage* 'init)

  ;; Register struct declarations
  (cast3c-register-structs-with-cspc!)

  'ok)

;; Reset cspc per-unit state between procedure compilation units.
;; Clears intermediate text, analysis tables, and codegen state.
;; Does NOT clear *the-func-tbl*, *the-struct-tbl*, *the-funcs*,
;; *the-structs*, *language-mode*, or any immutable constants.
;; See cast3/doc/cspc-globals-classification.md for the full inventory.
(define (cast3c-reset-compile-state!)
  ;; Intermediate text variables (passes.scm)
  (clear-texts!)  ;; resets text1..text9
  (set! *the-text* '())
  (set! text0 '())

  ;; Initialization state
  (set! *the-inits* '(sequence))
  (set! *the-initvars* '())

  ;; Analysis tables (built during compile6!/make-the-tables)
  (set! *the-globals* (make-hash-table 16 atom-hash))
  (set! *the-struct-decls* '())
  (set! *the-ass-tbl* #f)
  (set! *the-use-tbl* #f)
  (set! *the-dcl-tbl* #f)
  (set! *the-arr-tbl* #f)
  (set! *the-prt-tbl* #f)
  (set! *the-rng-tbl* #f)
  (set! *the-loop-indices* '())
  (set! *proposed-types* #f)
  (set! *the-global-ranges* #f)

  ;; Analyze-program results
  (set! *analyze-result* #f)

  ;; Inline state
  (set! *cbr-aliases* '())

  ;; Stage tracking
  (set! *stage* 'init)

  ;; Re-register struct declarations (they persist but
  ;; compile5! overwrites *the-struct-decls*)
  (cast3c-register-structs-with-cspc!)

  'ok)

;; Transfer cast3c record types to cspc's *the-struct-decls*.
;; cspc format: ((index . (name (decl1 (id field) type none) ...)) ...)
;; cast3c format: (name . ((field-name offset width) ...))
;; Can be called multiple times (idempotent — resets *the-struct-decls*).
(define (cast3c-register-structs-with-cspc!)
  (set! *the-struct-decls* '())
  (let ((idx 0))
    (for-each
     (lambda (entry)
       (let* ((name (car entry))
              (sym-name (if (string? name) (string->symbol name) name))
              (fields (cdr entry))
              (cspc-fields
               (map (lambda (f)
                      (let* ((fname (car f))
                             ;; Layout now includes cspc type as 4th element
                             (ftype (if (> (length f) 3) (cadddr f)
                                       (list 'integer #f #f (caddr f) '()))))
                        ;; cspc decl1 format: (decl1 (id name) type dir init)
                        ;; dir=none, init=() (empty list = no initializer)
                        ;; get-decl1-init uses caddddr which needs 5 elements
                        (list 'decl1
                              (list 'id (if (string? fname) (string->symbol fname) fname))
                              ftype
                              'none
                              '())))
                    fields))
              ;; Build structdecl node for *the-struct-tbl*
              (structdecl (cons 'structdecl (cons sym-name cspc-fields))))
         (set! *the-struct-decls*
               (cons (cons idx (cons sym-name cspc-fields))
                     *the-struct-decls*))
         ;; Also register in *the-struct-tbl* (hash table used by
         ;; derive-type and the pipeline passes for member-access).
         (if *the-struct-tbl*
             (*the-struct-tbl* 'add-entry! sym-name structdecl))
         (set! idx (+ idx 1))))
     *cast3c-record-types*)))


;; ===================================================================
;; 2. Build cspc cellinfo from CHP-3 port declarations
;; ===================================================================

;; Extract bit-width from a CHP-3 type expression (best effort).
;; Operates on the RAW CHP-3 type (before cast3c-convert-type).
(define (cast3c-type-bit-width ty)
  (cond
    ((not (pair? ty)) 32)
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((width (cadddr ty)))
       (cond ((number? width) width)
             ((null? width) 32)
             (else 32))))
    ;; New format: (boolean #f) → 1 bit
    ((eq? (car ty) 'boolean) 1)
    ;; New format: (string #f) → unbounded
    ((eq? (car ty) 'string) 32)
    ;; Old format types
    ;; Unbounded types: no fixed width (DynamicInt at runtime)
    ((memq (car ty) '(nat-unbounded int-unbounded)) 'unbounded)
    ((eq? (car ty) 'nat-sugar-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         (if (number? (cadr ty)) (cadr ty) 32)))
    ((eq? (car ty) 'int-sugar-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         (if (number? (cadr ty)) (cadr ty) 32)))
    ((eq? (car ty) 'bits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         (if (number? (cadr ty)) (cadr ty) 32)))
    ((eq? (car ty) 'sbits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty))
         (if (number? (cadr ty)) (cadr ty) 32)))
    ((eq? (car ty) 'bool-type) 1)
    ;; nat[lo..hi]: width from range
    ((eq? (car ty) 'nat-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-ceiling-log2 (+ hi 1))
           32)))
    ;; int[lo..hi]: signed width from range
    ((eq? (car ty) 'int-type)
     (let ((lo (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                   (cadr (cadr ty)) (cadr ty)))
           (hi (if (and (pair? (caddr ty)) (eq? (car (caddr ty)) 'int-lit))
                   (cadr (caddr ty)) (caddr ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-signed-width lo hi)
           32)))
    ;; Named type: look up in the Phase E type-width table
    ;; Handle (named-type "X"), (id sym), and (ident "X")
    ((memq (car ty) '(named-type id ident))
     (let* ((raw (cadr ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((entry (assoc name *cast3c-type-widths*)))
         (if entry (cdr entry)
             ;; Try type-defs table for alias resolution
             (let ((td (assoc name *cast3c-type-defs-table*)))
               (if td
                   (cast3c-type-bit-width (cdr td))
                   (error "cast3c: unresolved named type width in cast3c-type-bit-width: " ty)))))))
    ;; Enum type: width from value count
    ((eq? (car ty) 'enum-type)
     (let ((count (length (cdr ty))))
       (cast3c-ceiling-log2 count)))
    ;; Represents type: width from encoding of the underlying enum
    ((eq? (car ty) 'represents-type)
     (let* ((inner (cadr ty))
            (encoding (caddr ty))
            ;; Resolve inner type name to enum entry
            (inner-name (cond
                         ((string? inner) inner)
                         ((and (pair? inner) (memq (car inner) '(ident id named-type)))
                          (let ((n (cadr inner)))
                            (if (symbol? n) (symbol->string n) n)))
                         (else #f)))
            ;; Look up enum in registry
            (enum-entry (if inner-name
                            (assoc inner-name *cast3c-enum-types*)
                            #f)))
       (if (not enum-entry)
           ;; Enum not registered yet — try resolving inner type width
           (if (pair? inner)
               (cast3c-type-bit-width inner)
               (error "cast3c: unresolved represents-type in cast3c-type-bit-width: " ty))
           ;; Compute width from encoding
           (let* ((values (cdr enum-entry))
                  (count  (length values))
                  (enc-name (if (and (pair? encoding)
                                     (eq? (car encoding) 'encoding-named))
                                (cadr encoding) #f)))
             (cond
              ((equal? enc-name "onehot") count)
              ((or (equal? enc-name "ord") (equal? enc-name "gray"))
               (cast3c-ceiling-log2 count))
              ;; Explicit encoding: max bit width of all encoded values
              (else
               (let ((max-val (apply max (map cdr values))))
                 (cast3c-ceiling-log2 (+ max-val 1)))))))))
    ;; Record type: sum of field widths
    ((eq? (car ty) 'record-type)
     (let ((fields (filter (lambda (f)
                             (and (pair? f) (eq? (car f) 'field)))
                           (cdr ty))))
       (apply + (map (lambda (f) (cast3c-type-bit-width (caddr f))) fields))))
    (else 32)))


;; Build a single port-definition entry for cellinfo.
(define (cast3c-make-port-def name dir width)
  (if (eq? width 'unbounded)
      ;; Reference channel: unbounded type, no bit width.
      ;; Uses standard.channel.ref marker (CHP-3 only).
      (list 'port-definition name dir
            (list 'channel 'standard.channel.ref '(0)
                  1 0 'f
                  (list
                   (list 'port-definition 'C 'out
                         (list 'structure 'standard.channel.bdc
                               (list (list 'port-definition 'q 'out '(node #f 1))
                                     (list 'port-definition 'a 'in '(node #f 1)))))
                   (list 'port-definition 'D 'out
                         (list 'node #t 0)))))
      ;; Bounded channel: existing width-based path.
      (list 'port-definition name dir
            (list 'channel 'standard.channel.bd (list width)
                  1 (expt 2 width) 'f
                  (list
                   (list 'port-definition 'C 'out
                         (list 'structure 'standard.channel.bdc
                               (list (list 'port-definition 'q 'out '(node #f 1))
                                     (list 'port-definition 'a 'in '(node #f 1)))))
                   (list 'port-definition 'D 'out
                         (list 'node #t width)))))))

(define (cast3c-build-cellinfo proc-name ports)
  ;; Build cellinfo matching cspc's expected format.
  ;; Port arrays emit a single port-definition with (array (range LO HI) CHANNEL)
  ;; type, matching the format cspc and codegen-m3 handle natively.
  (let* ((user-port-defs
          (map (lambda (port)
                 (let* ((name-str (cadr port))
                        (dir  (case (caddr port)
                                ((-) 'in)
                                ((+) 'out)
                                ((+-) 'inout)
                                (else 'in)))
                        (ty   (cadddr port)))
                   ;; Check for array port type
                   (if (and (pair? ty) (eq? (car ty) 'array-type))
                       ;; Port array: emit single port-definition with
                       ;; (array (range LO HI) CHANNEL-DEF) wrapper
                       (let* ((bounds (array-type-bounds ty))
                              (lo   (cast3c-lit-value (car bounds) 0))
                              (hi   (cast3c-lit-value (cadr bounds) 0))
                              (elem (caddr bounds))
                              (width (cast3c-type-bit-width elem))
                              (scalar-def (cast3c-make-port-def
                                           (string->symbol name-str) dir width))
                              ;; Extract the channel type from the scalar def
                              ;; (port-definition NAME DIR CHANNEL-TYPE)
                              (chan-type (cadddr scalar-def)))
                         (list 'port-definition (string->symbol name-str) dir
                               (list 'array (list 'range lo hi) chan-type)))
                       ;; Scalar port
                       (let ((width (cast3c-type-bit-width ty)))
                         (cast3c-make-port-def (string->symbol name-str) dir width)))))
               ports))
         ;; Standard system ports that cspc expects on every process
         (sys-ports
          (list (list 'port-definition 'Vdd 'in '(node #f 1))
                (list 'port-definition 'GND 'in '(node #f 1))
                (list 'port-definition '_RESET 'in '(node #f 1))
                (list 'port-definition 'START 'in '(node #f 1))
                (list 'port-definition 'DLY 'in '(node #f 1))
                (list 'port-definition 'CAPTURE 'in '(node #f 1))
                (list 'port-definition 'PASSTHRU 'in '(node #f 1))
                (list 'port-definition 'INJECT 'in '(node #f 1))))
         (all-ports (append user-port-defs sys-ports)))
    (list 'cellinfo proc-name proc-name '() all-ports)))


;; ===================================================================
;; 3. Extract a process from a cast3-file S-expression
;; ===================================================================

(define (cast3c-extract-process sexp)
  (define mod-name #f)
  (define ports '())
  (define chp-body #f)
  (define ext-binding #f)   ;; (binding "lang" "entry-name") for external

  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'module)
       (set! mod-name (cadr node))
       ;; Recurse into module children to find chp, reveal, etc.
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))
      ((eq? (car node) 'process-type)
       (set! ports (filter (lambda (p)
                             (and (pair? p) (eq? (car p) 'port)))
                           (cdr node))))
      ((eq? (car node) 'chp)
       (set! chp-body (cadr node)))
      ;; CHP-3 mode: recognize external-process reveals
      ;; (external-process (binding "lang" "entry-name"))
      ((and (eq? (car node) 'external-process) (chp3-mode?))
       (let ((binding-clause (cadr node)))
         (if (and (pair? binding-clause)
                  (eq? (car binding-clause) 'binding))
             (set! ext-binding binding-clause))))
      (else
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))))

  (walk sexp)

  (if (not mod-name)
      (error "cast3c: no module found in S-expression"))
  ;; chp-body may be #f for library modules (procedures only).
  ;; Return: (mod-name ports chp-body ext-binding)
  ;; ext-binding is #f for normal CHP processes, or (binding "lang" "entry")
  (list mod-name ports chp-body ext-binding))


;; ===================================================================
;; 3a. AST node accessors for func-def / func-external
;; ===================================================================
;;
;; func-def:      (func-def "name" (formals ...) ret-type body)
;; func-external: (func-external "name" (formals ...) ret-type (binding "lang" "M3.Proc"))
;; proc-table entry: (name formals-node ret-type body)

(define (get-func-def-name fd)      (cadr fd))      ;; "name" string
(define (get-func-def-formals fd)   (caddr fd))      ;; (formals (formal ...) ...)
(define (get-func-def-ret-type fd)  (cadddr fd))     ;; return type node or ()
(define (get-func-def-body fd)      (car (cddddr fd))) ;; body node

;; proc-table entry: (name formals-node ret-type body)
(define (get-proc-entry-name pe)    (car pe))
(define (get-proc-entry-formals pe) (cadr pe))
(define (get-proc-entry-ret-type pe)(caddr pe))
(define (get-proc-entry-body pe)    (cadddr pe))

;; ===================================================================
;; 4. Main compilation flow
;; ===================================================================

;; Extract func-def nodes from a sexp tree
(define (cast3c-extract-proc-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'func-def) (list sexp))
    (else (apply append (map cast3c-extract-proc-defs (cdr sexp))))))

;; Extract func-external nodes (with binding) from a sexp tree
;; Format: (func-external "name" (formals ...) ret-type (binding "lang" "Module.Proc"))
(define (cast3c-extract-proc-externals sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'func-external) (list sexp))
    (else (apply append (map cast3c-extract-proc-externals (cdr sexp))))))

;; Procedure table: name → (formals return-type body)
;; func-def: (func-def "name" (formals (formal "x" type) ...) ret-type body)
(define *cast3c-proc-table* '())

;; External procedure table: name → ("lang" "Module.Proc" formals ret-type)
(define *cast3c-external-table* '())

(define (cast3c-register-procs! sexp)
  ;; Don't reset — merge with existing entries (design-level functions
  ;; persist across per-process compilations).
  (cast3c-register-builtins!)
  (let ((func-defs (cast3c-extract-proc-defs sexp)))
    ;; CHP-3 mode: func-defs are procedures — compiled as separate
    ;; cspc compilation units (see procedure-compilation.tex).
    ;; Tasks go in the func-tbl for inlining by inline.scm.
    ;; FCSP mode: all functions are inlined (original behavior).
    (if (not (chp3-mode?))
        (begin
          (for-each
           (lambda (fd)
             (let* ((name (get-func-def-name fd))
                    (formals-node (get-func-def-formals fd))
                    (ret-type (get-func-def-ret-type fd))
                    (body-raw (get-func-def-body fd))
                    (body (cast3c-substitute-constants body-raw)))
               (set! *cast3c-proc-table*
                     (cons (list name formals-node ret-type body)
                           *cast3c-proc-table*))))
           func-defs)
          (if (not (null? *cast3c-proc-table*))
              (begin
                (display (string-append "cast3c: registered "
                                        (number->string (length *cast3c-proc-table*))
                                        " procedure(s) for inlining"))
                (newline))))
        ;; CHP-3: register procedure skeletons in cspc's func-tbl.
        ;; Skeletons have (procedure-skeleton) as body -- the inliner
        ;; sees procedure-def? = true and emits proc-call instead
        ;; of inlining.
        (begin
          ;; Ensure func-tbl exists (may not be initialized yet if
          ;; cast3c-register-procs! runs before cast3c-init-globals!).
          (if (not *the-func-tbl*)
              (begin
                (set! *the-funcs* '())
                (set! *the-func-tbl* (make-object-hash-table
                                       (lambda (x) (if (pair? x) (cadr x) ""))
                                       '()))))
          (if (not (null? func-defs))
              (begin
                (for-each
                 (lambda (fd)
                   (let* ((name (get-func-def-name fd))
                          (sym-name (if (string? name)
                                        (string->symbol name) name))
                          (formals (get-func-def-formals fd))
                          (ret-type-raw (get-func-def-ret-type fd))
                          (is-void-raw (or (null? ret-type-raw)
                                          (and (pair? ret-type-raw)
                                               (eq? (car ret-type-raw) 'void-type))))
                          (ret-type (if is-void-raw
                                       '()
                                       (cast3c-convert-type ret-type-raw)))
                          (skeleton `(function ,sym-name ,formals
                                               ,ret-type
                                               (procedure-skeleton))))
                     (*the-func-tbl* 'add-entry! sym-name skeleton)))
                 func-defs)
                (display (string-append "cast3c: registered "
                                        (number->string (length func-defs))
                                        " procedure skeleton(s) in func-tbl"))
                (newline)))))
    ;; Register external procedures (with M3 bindings)
    (let ((ext-defs (cast3c-extract-proc-externals sexp)))
      (for-each
       (lambda (fd)
         (let* ((name (get-func-def-name fd))
                (formals-node (get-func-def-formals fd))
                (ret-type (get-func-def-ret-type fd))
                (rest (cddddr fd))
                ;; Look for (binding "lang" "Module.Proc") in the rest
                (binding-node (if (and (pair? rest) (pair? (car rest))
                                       (eq? (car (car rest)) 'binding))
                                  (car rest) #f))
                (lang (if binding-node (cadr binding-node) #f))
                (target (if binding-node (caddr binding-node) #f)))
           (if (and lang target)
               (begin
                 (set! *cast3c-external-table*
                       (cons (list name lang target formals-node ret-type)
                             *cast3c-external-table*))))))
       ext-defs)
      (if (not (null? *cast3c-external-table*))
          (begin
            (display (string-append "cast3c: registered "
                                    (number->string (length *cast3c-external-table*))
                                    " external procedure(s)"))
            (newline))))))

;; ===================================================================
;; Built-in utility functions: min, max, abs, log2
;; ===================================================================
;;
;; FCSP has these as primitives.  CHP-3 users expect min(a,b), max(a,b),
;; abs(x), and log2(x) to work.  We inline them as if/else patterns
;; through the existing cast3c-inline-func-calls mechanism.

(define *cast3c-builtins-registered* #f)

(define (cast3c-register-builtins!)
  (if (not *cast3c-builtins-registered*)
      (let ((nat-t '(nat-unbounded)))
        ;; min(a, b): if a < b then a else b
        ;;   result := a; if b < a then result := b; else skip
        (set! *cast3c-proc-table*
              (cons
               (list "min"
                     (list 'formals
                           (list 'formal "a" nat-t)
                           (list 'formal "b" nat-t))
                     nat-t
                     (list 'seq
                           (list 'assign (list 'ident "min") (list 'ident "a"))
                           (list 'det-sel
                                 (list 'guard
                                       (list 'lt (list 'ident "b") (list 'ident "a"))
                                       (list 'assign (list 'ident "min") (list 'ident "b")))
                                 (list 'else-guard (list 'skip)))))
               *cast3c-proc-table*))
        ;; max(a, b): if a > b then a else b
        (set! *cast3c-proc-table*
              (cons
               (list "max"
                     (list 'formals
                           (list 'formal "a" nat-t)
                           (list 'formal "b" nat-t))
                     nat-t
                     (list 'seq
                           (list 'assign (list 'ident "max") (list 'ident "a"))
                           (list 'det-sel
                                 (list 'guard
                                       (list 'gt (list 'ident "b") (list 'ident "a"))
                                       (list 'assign (list 'ident "max") (list 'ident "b")))
                                 (list 'else-guard (list 'skip)))))
               *cast3c-proc-table*))
        ;; abs(x): if x < 0 then -x else x
        ;; Since CHP-3 nat types can't be negative, abs is usually identity.
        ;; For signed int types, check sign bit.  Simple form: just return x
        ;; (conservative — caller should use signed comparison for real abs).
        (set! *cast3c-proc-table*
              (cons
               (list "abs"
                     (list 'formals (list 'formal "x" nat-t))
                     nat-t
                     (list 'assign (list 'ident "abs") (list 'ident "x")))
               *cast3c-proc-table*))
        ;; log2(x): ceiling log base 2.  Unrolled as a cascade of shifts
        ;; up to 32 bits (covers all practical uses).  For each bit,
        ;; check if x has reached that power of 2.  This is loop-free
        ;; so the inliner can handle it at expression lift.
        ;;
        ;; Simplified: return 0 for now.  Constant-propagation in cspc
        ;; can often compute log2 at compile time for literal args.
        ;; For runtime log2, user should use bit manipulation directly.
        (set! *cast3c-proc-table*
              (cons
               (list "log2"
                     (list 'formals (list 'formal "x" nat-t))
                     nat-t
                     (list 'assign (list 'ident "log2") (list 'int-lit 0)))
               *cast3c-proc-table*))
        ;; b2i(x): boolean-to-integer.
        ;; Input x is boolean (comparison result).  The inline expansion
        ;; creates a boolean-typed parameter that the guard can use
        ;; directly.  Result is nat (0 or 1).
        ;;   b2i := 0; [ x -> b2i := 1 [] else -> skip ]
        (set! *cast3c-proc-table*
              (cons
               (list "b2i"
                     (list 'formals (list 'formal "x" '(bool-type)))
                     nat-t
                     (list 'seq
                           (list 'assign (list 'ident "b2i") (list 'int-lit 0))
                           (list 'det-sel
                                 (list 'guard (list 'ident "x")
                                       (list 'assign (list 'ident "b2i") (list 'int-lit 1)))
                                 (list 'else-guard (list 'skip)))))
               *cast3c-proc-table*))
        (set! *cast3c-builtins-registered* #t))))


;; Inline function calls in a sexp tree.
;; Two modes:
;;   1. (assign LHS (call "name" args...)) at statement level:
;;      → (seq decls param-assigns body (assign LHS (ident "ret-var")))
;;   2. (call "name" args...) in expression context:
;;      Creates a temp variable and wraps the containing statement
;;      with the inlined body prelude.
;;
;; Expression-level calls are handled by lifting them to a temp variable.
;; We first walk the sexp to find (call ...) in expr context and replace
;; them with (ident "temp"), collecting prelude statements.
(define *cast3c-inline-counter* 0)

;; Extract local variable names from a function body.
;; Finds all (var-decl "name" ...) and (var-decl-init "name" ...) nodes.
(define (cast3c-extract-local-vars body)
  (cond
    ((not (pair? body)) '())
    ((and (memq (car body) '(var-decl var-decl-init var-decl-infer))
          (string? (cadr body)))
     (list (cadr body)))
    (else (apply append (map cast3c-extract-local-vars (cdr body))))))

(define (cast3c-make-inline-block name args sfx)
  ;; Build the inline prelude for a function call.
  ;; Returns (ret-var-ident . prelude-stmts) where prelude-stmts is a
  ;; list of statements to prepend before use.
  (let* ((entry (assoc name *cast3c-proc-table*))
         (formals-node (cadr entry))
         (ret-type (caddr entry))
         (body (cadddr entry))
         (formals (filter (lambda (f) (and (pair? f) (eq? (car f) 'formal)))
                           (cdr formals-node)))
         (param-names (map cadr formals))
         (ret-var (string-append name sfx))
         ;; Also rename local variables to avoid name collisions when
         ;; the inlined body is inserted into a context that has
         ;; variables with the same names.
         (local-vars (cast3c-extract-local-vars body))
         (all-renames (append
                       (list (cons name ret-var))
                       (map (lambda (p) (cons p (string-append p sfx)))
                            param-names)
                       (map (lambda (v) (cons v (string-append v sfx)))
                            local-vars)))
         (subst-body (cast3c-rename-in-sexp body all-renames))
         (param-assigns
          (map (lambda (formal arg)
                 (list 'assign (list 'ident (string-append (cadr formal) sfx)) arg))
               formals args))
         ;; Extract formal type: (formal name type) → type is 3rd elem,
         ;; but (formal name dir type) with a direction marker (-, +, +-)
         ;; means type is 4th elem.  Direction markers are symbols like
         ;; -, +, +- from `procedure f(x : -word)`.
         (param-decls
          (map (lambda (formal)
                 (let ((ty (if (and (= (length formal) 4)
                                    (memq (caddr formal) '(- + +-)))
                               (cadddr formal)   ;; skip direction
                               (caddr formal)))) ;; no direction
                   (list 'var-decl (string-append (cadr formal) sfx) ty)))
               formals))
         ;; Skip return-var declaration for void procedures
         (is-void (and (pair? ret-type) (eq? (car ret-type) 'void-type)))
         (ret-decl (if is-void '() (list (list 'var-decl ret-var ret-type)))))
    (cons ret-var
          (append ret-decl param-decls param-assigns (list subst-body)))))

;; Generate copy-back assignments for output (+) and read-write (+-)
;; parameters.  After inlining, modifications to the local copy need
;; to propagate back to the actual argument.
(define (cast3c-make-copybacks formals args sfx)
  (let loop ((fs formals) (as args) (acc '()))
    (if (or (null? fs) (null? as))
        (reverse acc)
        (let* ((formal (car fs))
               (arg (car as))
               (dir (if (and (= (length formal) 4)
                             (memq (caddr formal) '(- + +-)))
                        (caddr formal) '-))
               (param-name (cadr formal)))
          (if (memq dir '(+ +-))
              ;; Output param: copy inlined var back to actual
              (loop (cdr fs) (cdr as)
                    (cons (list 'assign arg
                                (list 'ident (string-append param-name sfx)))
                          acc))
              (loop (cdr fs) (cdr as) acc))))))

(define (cast3c-inline-func-calls sexp)
  (cond
    ((not (pair? sexp)) sexp)

    ;; Dequalify: (call-qualified "Mod" "name" args...) → (call "name" args...)
    ;; then recurse so the normal call-inline modes can match.
    ((eq? (car sexp) 'call-qualified)
     (cast3c-inline-func-calls
      (cons 'call (cons (caddr sexp) (cdddr sexp)))))

    ;; Mode 1: (assign LHS (call "name" args...))
    ((and (eq? (car sexp) 'assign)
          (pair? (caddr sexp))
          (eq? (car (caddr sexp)) 'call)
          (string? (cadr (caddr sexp)))
          (assoc (cadr (caddr sexp)) *cast3c-proc-table*))
     (let* ((lhs (cadr sexp))
            (call-expr (caddr sexp))
            (name (cadr call-expr))
            (args (map cast3c-inline-func-calls (cddr call-expr)))
            (sfx (begin (set! *cast3c-inline-counter*
                              (+ *cast3c-inline-counter* 1))
                        (string-append "_il" (number->string *cast3c-inline-counter*))))
            (block (cast3c-make-inline-block name args sfx))
            (ret-var (car block))
            (prelude (cdr block))
            ;; Copy-back for output parameters
            (entry (assoc name *cast3c-proc-table*))
            (formals-node (cadr entry))
            (formals (filter (lambda (f) (and (pair? f) (eq? (car f) 'formal)))
                             (cdr formals-node)))
            (copybacks (cast3c-make-copybacks formals args sfx)))
       (cast3c-inline-func-calls
        (cons 'seq (append prelude
                           (list (list 'assign lhs (list 'ident ret-var)))
                           copybacks)))))

    ;; Mode 4: bare (call "name" args...) at statement level (void call)
    ((and (eq? (car sexp) 'call)
          (string? (cadr sexp))
          (assoc (cadr sexp) *cast3c-proc-table*))
     (let* ((name (cadr sexp))
            (args (map cast3c-inline-func-calls (cddr sexp)))
            (sfx (begin (set! *cast3c-inline-counter*
                              (+ *cast3c-inline-counter* 1))
                        (string-append "_il" (number->string *cast3c-inline-counter*))))
            (block (cast3c-make-inline-block name args sfx))
            (prelude (cdr block))
            ;; Add copy-back for output parameters
            (entry (assoc name *cast3c-proc-table*))
            (formals-node (cadr entry))
            (formals (filter (lambda (f) (and (pair? f) (eq? (car f) 'formal)))
                             (cdr formals-node)))
            (copybacks (cast3c-make-copybacks formals args sfx)))
       (cast3c-inline-func-calls
        (cons 'seq (append prelude copybacks)))))

    ;; Mode 2: (guard (eq (call "name" args...) val) body)
    ;; Lift the call to a temp, insert prelude before the guard context
    ;; Generic: any (call ...) in a guard expression → lift to prelude
    ((and (eq? (car sexp) 'guard)
          (cast3c-has-func-call? (cadr sexp)))
     (let* ((result (cast3c-lift-func-calls (cadr sexp)))
            (new-expr (car result))
            (prelude (cdr result))
            ;; Recursively inline in prelude (handles nested calls like
            ;; sub_overflows calling add_overflows)
            (prelude (map cast3c-inline-func-calls prelude))
            (new-body (cast3c-inline-func-calls (caddr sexp))))
       (if (null? prelude)
           (list 'guard new-expr new-body)
           ;; Wrap: guard becomes (guard #t (seq prelude (sel (guard expr body) (else skip))))
           (list 'guard #t
                 (cons 'seq
                       (append prelude
                               (list (list 'sel
                                           (list 'guard new-expr new-body)
                                           (list 'else-guard '(skip))))))))))

    ;; Mode 3: statements with function calls in sub-expressions
    ;; e.g., (send port (call "fn" args)) or (assign lhs (add x (call "fn" y)))
    ;; Lift all calls to prelude assignments, replace with temp idents
    ((and (pair? sexp)
          (memq (car sexp) '(send assign print))
          (cast3c-has-func-call? sexp))
     (let* ((result (cast3c-lift-func-calls-from-stmt sexp))
            (new-stmt (car result))
            (prelude (cdr result))
            (prelude (map cast3c-inline-func-calls prelude)))
       (if (null? prelude)
           (cast3c-inline-func-calls new-stmt)
           (cast3c-inline-func-calls
            (cons 'seq (append prelude (list new-stmt)))))))

    ;; Recurse
    (else (map cast3c-inline-func-calls sexp))))

;; Check if a sexp contains a (call ...) to a known function
(define (cast3c-has-func-call? sexp)
  (cond
    ((not (pair? sexp)) #f)
    ((and (eq? (car sexp) 'call)
          (string? (cadr sexp))
          (assoc (cadr sexp) *cast3c-proc-table*))
     #t)
    ;; Also match (call-qualified "Mod" "name" ...) where "name" is known
    ((and (eq? (car sexp) 'call-qualified)
          (string? (caddr sexp))
          (assoc (caddr sexp) *cast3c-proc-table*))
     #t)
    (else (or (cast3c-has-func-call? (car sexp))
              (cast3c-has-func-call? (cdr sexp))))))

;; Lift function calls from an expression to prelude statements.
;; Returns (new-expr . prelude-stmts)
(define (cast3c-lift-func-calls expr)
  (cond
    ((not (pair? expr)) (cons expr '()))
    ((and (eq? (car expr) 'call)
          (string? (cadr expr))
          (assoc (cadr expr) *cast3c-proc-table*))
     (let* ((name (cadr expr))
            (args (cddr expr))
            (sfx (begin (set! *cast3c-inline-counter*
                              (+ *cast3c-inline-counter* 1))
                        (string-append "_il" (number->string *cast3c-inline-counter*))))
            (block (cast3c-make-inline-block name args sfx))
            (ret-var (car block))
            (prelude (cdr block)))
       (cons (list 'ident ret-var) prelude)))
    ;; Dequalify call-qualified then handle as regular call
    ((and (eq? (car expr) 'call-qualified)
          (string? (caddr expr))
          (assoc (caddr expr) *cast3c-proc-table*))
     (cast3c-lift-func-calls
      (cons 'call (cons (caddr expr) (cdddr expr)))))
    (else
     ;; Recurse into sub-expressions, collecting preludes
     (let loop ((items (cdr expr)) (new-items '()) (all-prelude '()))
       (if (null? items)
           (cons (cons (car expr) (reverse new-items)) all-prelude)
           (let* ((result (cast3c-lift-func-calls (car items)))
                  (new-item (car result))
                  (prelude (cdr result)))
             (loop (cdr items)
                   (cons new-item new-items)
                   (append all-prelude prelude))))))))

;; Lift function calls from a statement's sub-expressions.
;; Returns (new-stmt . prelude-stmts)
(define (cast3c-lift-func-calls-from-stmt stmt)
  ;; Apply cast3c-lift-func-calls to each sub-expression
  (let loop ((items (cdr stmt)) (new-items '()) (all-prelude '()))
    (if (null? items)
        (cons (cons (car stmt) (reverse new-items)) all-prelude)
        (let* ((item (car items))
               (result (if (pair? item)
                           (cast3c-lift-func-calls item)
                           (cons item '())))
               (new-item (car result))
               (prelude (cdr result)))
          (loop (cdr items)
                (cons new-item new-items)
                (append all-prelude prelude))))))

;; Rename identifiers in a sexp tree.
;; renames: ((old-name . new-name) ...)
(define (cast3c-rename-in-sexp sexp renames)
  (cond
    ((not (pair? sexp)) sexp)
    ;; Old format: (ident "name") → (ident "new-name")
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp))
          (assoc (cadr sexp) renames))
     (list 'ident (cdr (assoc (cadr sexp) renames))))
    ;; New format: (id sym) → (id new-sym)
    ((and (eq? (car sexp) 'id)
          (symbol? (cadr sexp))
          (assoc (symbol->string (cadr sexp)) renames))
     (list 'id (string->symbol (cdr (assoc (symbol->string (cadr sexp)) renames)))))
    ;; (var-decl "name" type) → (var-decl "new-name" type')
    ;; Also var-decl-init, var-decl-infer
    ((and (memq (car sexp) '(var-decl var-decl-init var-decl-infer))
          (string? (cadr sexp))
          (assoc (cadr sexp) renames))
     (cons (car sexp)
           (cons (cdr (assoc (cadr sexp) renames))
                 (map (lambda (s) (cast3c-rename-in-sexp s renames))
                      (cddr sexp)))))
    ;; Recurse
    (else (map (lambda (s) (cast3c-rename-in-sexp s renames))
               sexp))))

;; Substitute formal parameter names with actual argument expressions
(define (cast3c-subst-in-sexp sexp param-names actuals)
  (cond
    ((not (pair? sexp)) sexp)
    ;; Old format: (ident "param") → actual
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp))
          (member (cadr sexp) param-names))
     (let loop ((ps param-names) (as actuals))
       (cond
         ((null? ps) sexp)
         ((equal? (car ps) (cadr sexp)) (car as))
         (else (loop (cdr ps) (cdr as))))))
    ;; New format: (id sym) → actual
    ((and (eq? (car sexp) 'id)
          (symbol? (cadr sexp))
          (member (symbol->string (cadr sexp)) param-names))
     (let loop ((ps param-names) (as actuals))
       (cond
         ((null? ps) sexp)
         ((equal? (car ps) (symbol->string (cadr sexp))) (car as))
         (else (loop (cdr ps) (cdr as))))))
    ;; Recurse
    (else (map (lambda (s) (cast3c-subst-in-sexp s param-names actuals))
               sexp))))


;; ===================================================================
;; Constant substitution
;; ===================================================================
;;
;; STATUS ASSESSMENT (April 16, 2026):
;;
;; The const-def substitution path IS STILL NEEDED.  After the MIPS
;; enum refactor (commit e3db73dda), 5 MIPS scalar constants remain
;; (REG_MASK, MASK32, SIGN32, EXC_VECTOR, HALT_SENTINEL) with 42
;; body references in mips-seq.sexp.  Without this pass, cspc would
;; see (ident "MASK32") as an undefined variable defaulting to 0,
;; breaking all MIPS computation.
;;
;; Additionally, 96 FP design constants (BIAS, MAXEXP, MANT_MASK,
;; etc.) and 18 cast3c test constants would be affected if those
;; designs are compiled through cast3c.
;;
;; cspc's fold-constants pass does NOT replace this: it operates on
;; the already-compiled internal representation, not on the raw
;; S-expression input.  The cast3c substitution happens BEFORE the
;; cspc pipeline starts, converting (ident "X") → (int-lit N).
;;
;; The companion enum-ref substitution pass handles enum member
;; references (e.g., OP_SPECIAL → 0) and coexists with this pass.

;; Extract const-def nodes from a sexp tree
(define *cast3c-constants* '())

;; Interface-qualified constants: alist of ("IntfName" . (("member" . value) ...))
;; Populated by cast3c-register-constants! from (interface "Name" (const-def ...)).
(define *cast3c-iface-constants* '())

(define (cast3c-extract-const-value sexp)
  ;; Get the numeric value from a const-def value sexp.
  ;; Handles both old format (int-lit N) and new format (bare numbers/booleans).
  (cond
    ((number? sexp) sexp)
    ((boolean? sexp) sexp)
    ((and (pair? sexp) (eq? (car sexp) 'int-lit)) (cadr sexp))
    ((and (pair? sexp) (eq? (car sexp) 'hex-lit)) (cadr sexp))
    ((and (pair? sexp) (eq? (car sexp) 'bool-lit)) (cadr sexp))
    (else sexp)))

(define (cast3c-extract-const-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((memq (car sexp) '(const-def const))
     (let* ((raw-name (cadr sexp))
            (name (if (and (pair? raw-name) (eq? (car raw-name) 'id))
                      (let ((n (cadr raw-name)))
                        (if (symbol? n) (symbol->string n) n))
                      raw-name)))
       (list (cons name (cast3c-extract-const-value (caddr sexp))))))
    (else (apply append (map cast3c-extract-const-defs (cdr sexp))))))

;; Extract interface-level constants: for each (interface "Name" ...)
;; collect its const-def children into the qualified lookup table.
;; Handles computed constants (HALF = BYTE * 2) by iteratively
;; substituting earlier consts from the same interface scope.
(define (cast3c-extract-iface-constants sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'interface)
     (let* ((name (cadr sexp))
            (body (cddr sexp))
            (consts (filter (lambda (item)
                              (and (pair? item) (memq (car item) '(const-def const))))
                            body))
            ;; Build alist iteratively: each const can reference
            ;; earlier ones from the same interface.
            (alist (let loop ((remaining consts) (acc '()))
                     (if (null? remaining)
                         (reverse acc)
                         (let* ((cd (car remaining))
                                (raw-cname (cadr cd))
                                (cname (if (and (pair? raw-cname) (eq? (car raw-cname) 'id))
                                           (let ((n (cadr raw-cname)))
                                             (if (symbol? n) (symbol->string n) n))
                                           raw-cname))
                                (raw-val (caddr cd))
                                ;; Substitute earlier consts into this value
                                (subst-val (cast3c-fold-iface-const raw-val acc))
                                (val (cast3c-extract-const-value subst-val)))
                           (loop (cdr remaining)
                                 (cons (cons cname val) acc)))))))
       (if (null? alist) '()
           (list (cons name alist)))))
    (else (apply append (map cast3c-extract-iface-constants (cdr sexp))))))

;; Substitute known constants (from an alist of name→value) into an
;; expression sexp.  Also folds simple arithmetic if both sides are
;; literal after substitution.
(define (cast3c-fold-iface-const expr scope)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) expr)
    ;; (ident "X") → (int-lit val) if X is in scope
    ((and (eq? (car expr) 'ident) (string? (cadr expr)))
     (let ((hit (assoc (cadr expr) scope)))
       (if (and hit (number? (cdr hit)))
           (list 'int-lit (cdr hit))
           expr)))
    ;; (id sym) → value if sym is in scope (new format)
    ((and (eq? (car expr) 'id) (symbol? (cadr expr)))
     (let ((hit (assoc (symbol->string (cadr expr)) scope)))
       (if (and hit (number? (cdr hit)))
           (cdr hit)
           expr)))
    ;; Arithmetic: fold if both sides are literal after recursion
    ;; Handle both old (add, sub...) and new (+, -...) operators
    ((memq (car expr) '(add sub mul div mod exp lshift rshift + - * / % ** << >>))
     (let ((a (cast3c-fold-iface-const (cadr expr) scope))
           (b (cast3c-fold-iface-const (caddr expr) scope)))
       (let ((av (cast3c-extract-const-value a))
             (bv (cast3c-extract-const-value b)))
         (if (and (number? av) (number? bv))
             (case (car expr)
               ((add +) (+ av bv))
               ((sub -) (- av bv))
               ((mul *) (* av bv))
               ((div /) (if (= bv 0) 0 (quotient av bv)))
               ((mod %) (if (= bv 0) 0 (remainder av bv)))
               ((exp **) (expt av bv))
               ((lshift <<) (* av (expt 2 bv)))
               ((rshift >>) (quotient av (expt 2 bv))))
             (list (car expr) a b)))))
    ;; Recurse
    (else (map (lambda (x) (cast3c-fold-iface-const x scope)) expr))))

(define (cast3c-register-constants! sexp)
  (let ((consts (cast3c-extract-const-defs sexp))
        (iface-consts (cast3c-extract-iface-constants sexp)))
    (set! *cast3c-constants* (append consts *cast3c-constants*))
    (set! *cast3c-iface-constants*
          (append iface-consts *cast3c-iface-constants*))
    ;; Also extract set-literal const-defs from parsed import files.
    ;; These don't appear in the flat design because the elaborator
    ;; doesn't include interface-level set constants in the flat output.
    (if (and *elaborator-loaded*
             (not (null? (*elab-parsed-files* 'keys))))
        (for-each
         (lambda (key)
           (let ((fsexp (*elab-parsed-files* 'retrieve key)))
             (if (and (pair? fsexp) (not (eq? fsexp '*hash-table-search-failed*)))
                 (let walk ((items (cdr fsexp)))
                   (if (pair? items)
                       (let ((item (car items)))
                         (if (and (pair? item)
                                  (or (eq? (car item) 'interface)
                                      (eq? (car item) 'module)))
                             (for-each
                              (lambda (decl)
                                (if (and (pair? decl) (memq (car decl) '(const-def const)))
                                    (let* ((raw-n (cadr decl))
                                           (dn (if (and (pair? raw-n) (eq? (car raw-n) 'id))
                                                   (let ((nn (cadr raw-n)))
                                                     (if (symbol? nn) (symbol->string nn) nn))
                                                   raw-n)))
                                      (if (and (string? dn)
                                               (pair? (caddr decl))
                                               (eq? (car (caddr decl)) 'set-literal))
                                          (if (not (assoc dn *cast3c-constants*))
                                              (set! *cast3c-constants*
                                                    (cons (cons dn (caddr decl))
                                                          *cast3c-constants*)))))))
                              (cddr item)))
                         (walk (cdr items))))))))
         (*elab-parsed-files* 'keys)))
    ;; Resolve generic parameter bindings.  When a generic like
    ;; ArithOps(N : nat) is instantiated as ArithOps(32), the parameter
    ;; N must be in the constants table so that MASK = 2**N - 1 can be
    ;; evaluated.  Scan the constants table for unresolved references:
    ;; if a constant depends on (ident "X") and "X" is not registered
    ;; but a constant with the same value pattern exists, bind it.
    ;; Specifically: if "wordsize" is defined and "N" is not, bind
    ;; N = wordsize (common generic parameter pattern).
    (let ((ws (assoc "wordsize" *cast3c-constants*)))
      (if (and ws (number? (cdr ws))
               (not (assoc "N" *cast3c-constants*)))
          (set! *cast3c-constants*
                (cons (cons "N" (cdr ws)) *cast3c-constants*))))
    ;; Post-process: evaluate computed constants (e.g., jimmsize = wordsize - 6).
    ;; Iteratively resolve until no more changes.
    (let resolve-loop ((changed #t) (iters 0))
      (if (and changed (< iters 10))
          (let ((any-changed #f))
            (set! *cast3c-constants*
              (map (lambda (entry)
                     (if (and (pair? (cdr entry)) (not (number? (cdr entry)))
                              (not (eq? (car (cdr entry)) 'set-literal)))
                         (let ((ev (cast3c-eval-const-expr (cdr entry))))
                           (if (and (number? ev) (not (equal? ev (cdr entry))))
                               (begin (set! any-changed #t)
                                      (cons (car entry) ev))
                               entry))
                         entry))
                   *cast3c-constants*))
            (resolve-loop any-changed (+ iters 1)))))
    (if (not (null? consts))
        (begin
          (display (string-append "cast3c: registered "
                                  (number->string (length consts))
                                  " constant(s)"))
          (newline)
          ))
    (if (not (null? iface-consts))
        (begin
          (display (string-append "cast3c: registered "
                                  (number->string (length iface-consts))
                                  " interface constant scope(s)"))
          (newline)))))

;; Convert (bool-lit #t) → 1, (bool-lit #f) → 0 throughout an S-expression.
;; Prevents Scheme booleans from leaking into cspc, where fold-constants
;; treats #f as boolean and produces (if #f ...) forms from (& #f MASK).
;; cast3c-convert-bool-lits: DELETED.
;; Booleans are booleans.  The pipeline and codegen handle #t/#f natively.
;; (bool-lit #t/#f) nodes are converted to #t/#f by the adapter.

;; Substitute (ident "NAME") with constant value where NAME is a known constant.
;; Also resolve (field-access (ident "Intf") "member") for interface-qualified
;; constants: `Width.W` → (int-lit 8).
(define (cast3c-substitute-constants sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; Old format: (ident "NAME") where NAME is a constant → (int-lit value)
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp))
          (assoc (cadr sexp) *cast3c-constants*))
     (let ((val (cdr (assoc (cadr sexp) *cast3c-constants*))))
       (if (number? val)
           (list 'int-lit val)
           sexp)))
    ;; New format: (id sym) where sym is a constant → bare number
    ((and (eq? (car sexp) 'id)
          (symbol? (cadr sexp))
          (assoc (symbol->string (cadr sexp)) *cast3c-constants*))
     (let ((val (cdr (assoc (symbol->string (cadr sexp)) *cast3c-constants*))))
       (if (number? val)
           val
           sexp)))
    ;; Old format: (field-access (ident "Intf") "member") — qualified constant
    ((and (eq? (car sexp) 'field-access)
          (pair? (cadr sexp))
          (eq? (car (cadr sexp)) 'ident)
          (string? (cadr (cadr sexp)))
          (string? (caddr sexp)))
     (let* ((intf-name (cadr (cadr sexp)))
            (member    (caddr sexp))
            (intf-entry (assoc intf-name *cast3c-iface-constants*)))
       (if intf-entry
           (let ((member-entry (assoc member (cdr intf-entry))))
             (if (and member-entry (number? (cdr member-entry)))
                 (list 'int-lit (cdr member-entry))
                 (map cast3c-substitute-constants sexp)))
           (map cast3c-substitute-constants sexp))))
    ;; New format: (member-access (id Intf) field) — qualified constant
    ((and (eq? (car sexp) 'member-access)
          (pair? (cadr sexp))
          (eq? (car (cadr sexp)) 'id)
          (symbol? (cadr (cadr sexp)))
          (symbol? (caddr sexp)))
     (let* ((intf-name (symbol->string (cadr (cadr sexp))))
            (member    (symbol->string (caddr sexp)))
            (intf-entry (assoc intf-name *cast3c-iface-constants*)))
       (if intf-entry
           (let ((member-entry (assoc member (cdr intf-entry))))
             (if (and member-entry (number? (cdr member-entry)))
                 (cdr member-entry)
                 (map cast3c-substitute-constants sexp)))
           (map cast3c-substitute-constants sexp))))
    ;; Recurse
    (else (map cast3c-substitute-constants sexp))))

;; Substitute enum value references with integer literals.
;; Handles two forms:
;;   (field-access (ident "T") "value") — qualified enum access (T.value)
;;   (ident "NAME") — bare enum name (legacy, pre-scoped-enum code)
;; The elaborator now enforces qualified access (T.value), but bare names
;; may still appear in legacy designs.  Run AFTER type-defs are registered.
;;
;; The lookup uses cast3c-lookup-enum-constant which prefers the LAST
;; registered enum (so represents-types win over the bare enum-type they
;; reference, giving the explicit encoding rather than the ordinal one).
(define (cast3c-substitute-enum-refs sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; Old format: Qualified enum access: (field-access (ident "T") "value")
    ((and (eq? (car sexp) 'field-access)
          (pair? (cadr sexp))
          (eq? (car (cadr sexp)) 'ident)
          (string? (cadr (cadr sexp)))
          (string? (caddr sexp)))
     (let* ((type-name (cadr (cadr sexp)))
            (value-name (caddr sexp))
            ;; Prefer _repr encoding over _enum ordinal
            (repr-name (let ((len (string-length type-name)))
                         (if (and (> len 5)
                                  (string=? (substring type-name (- len 5) len)
                                            "_enum"))
                             (string-append (substring type-name 0 (- len 5))
                                            "_repr")
                             #f)))
            (repr-val (and repr-name
                           (cast3c-enum-lookup repr-name value-name)))
            (val (or repr-val (cast3c-enum-lookup type-name value-name))))
       (if val
           (list 'int-lit val)
           (map cast3c-substitute-enum-refs sexp))))
    ;; New format: (member-access (id T) value) — qualified enum access
    ((and (eq? (car sexp) 'member-access)
          (pair? (cadr sexp))
          (eq? (car (cadr sexp)) 'id)
          (symbol? (cadr (cadr sexp)))
          (symbol? (caddr sexp)))
     (let* ((type-name (symbol->string (cadr (cadr sexp))))
            (value-name (symbol->string (caddr sexp)))
            ;; If this is a T_enum type and there's a T_repr with
            ;; explicit encoding, use the repr's encoding value
            ;; (the hardware value) rather than the ordinal.
            (repr-name (let ((len (string-length type-name)))
                         (if (and (> len 5)
                                  (string=? (substring type-name (- len 5) len)
                                            "_enum"))
                             (string-append (substring type-name 0 (- len 5))
                                            "_repr")
                             #f)))
            (repr-val (and repr-name
                           (cast3c-enum-lookup repr-name value-name)))
            (val (or repr-val (cast3c-enum-lookup type-name value-name))))
       (if val
           val
           (map cast3c-substitute-enum-refs sexp))))
    ;; Old format: Bare enum name: (ident "NAME") — legacy support
    ((and (eq? (car sexp) 'ident)
          (string? (cadr sexp)))
     (let ((hit (cast3c-lookup-enum-constant (cadr sexp))))
       (if hit
           (list 'int-lit (cdr hit))
           sexp)))
    ;; New format: (id sym) — bare enum name
    ((and (eq? (car sexp) 'id)
          (symbol? (cadr sexp)))
     (let ((hit (cast3c-lookup-enum-constant (symbol->string (cadr sexp)))))
       (if hit
           (cdr hit)  ;; bare number in new format
           sexp)))
    (else (map cast3c-substitute-enum-refs sexp))))


;; ===================================================================
;; Pack/unpack expansion
;; ===================================================================

;; Build a var→record-type-name map from var1 decl nodes in the body.
;; Scans for (var1 (decl1 (id name) (structure #f record-name) ...))
(define (cast3c-build-var-type-map body)
  (define result '())
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((and (eq? (car node) 'var1)
            (pair? (cadr node))
            (eq? (car (cadr node)) 'decl1))
       (let* ((decl (cadr node))
              (id-node (cadr decl))
              (ty (caddr decl)))
         (if (and (pair? id-node) (eq? (car id-node) 'id))
             (cond
               ((and (pair? ty) (eq? (car ty) 'structure))
                (let ((var-name (cadr id-node))
                      (rec-name (caddr ty)))
                  (set! result
                        (cons (cons var-name
                                    (if (symbol? rec-name)
                                        (symbol->string rec-name)
                                        rec-name))
                              result))))
               ;; Also track array-typed vars for skip-zero-init
               ((and (pair? ty) (eq? (car ty) 'array))
                (set! result
                      (cons (cons (cadr id-node) '__array__)
                            result)))))))
      (else (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
  (walk body)
  result)

;; Look up which record type a variable has
(define (cast3c-var-record-type-map var-name var-map)
  ;; Try both symbol and string keys
  (let ((entry (or (assoc var-name var-map)
                   (assoc (if (symbol? var-name)
                              (symbol->string var-name)
                              (string->symbol var-name))
                          var-map))))
    (if entry (cdr entry) #f)))

;; cast3c-normalize-booleans: DELETED.
;; Booleans are booleans throughout.  The codegen handles (boolean ...)
;; types natively via m3-compile-boolean-assign (CspBoolean = M3 BOOLEAN).
;; Boolean formals use CspBoolean.T.  Integer-context use of booleans
;; emits ORD().  Guard variables keep their boolean type.

;; Build var1 declarations and self-assignments for procedure parameters.
;; The var1s go in *the-inits* so the pipeline sees them as "global"
;; declarations. The self-assignments (assign x x) mark each parameter
;; as "initialized" so patch-uninitialized-uses won't insert x := 0.
(define (cast3c-build-param-inits formals-node)
  (define (formal->decls f)
    (let* ((fname (cadr f))
           (rest (cddr f))
           (ftype (if (null? rest) (list 'integer #f #f '() '()) (car rest)))
           (cspc-type (cast3c-convert-type ftype))
           (sym (if (string? fname) (string->symbol fname) fname)))
      (list (list 'var1 (list 'decl1 (list 'id sym) cspc-type 'none '()))
            (list 'assign (list 'id sym) (list 'id sym)))))
  (if (and (pair? formals-node)
           (eq? (car formals-node) 'formals))
      (apply append (map formal->decls (cdr formals-node)))
      '()))

;; Build cspc program text for a procedure body.
;; Parameters are NOT included (they go in *the-inits*).
;; Includes parameter declarations (for type info), the return-value
;; declaration, and the body.  Parameters are also in *the-initvars*
;; to prevent patch-uninitialized-uses from patching them.
(define (cast3c-build-proc-text name formals-node ret-type cspc-body)
  (let* ((param-vars (cast3c-build-param-var1s formals-node))
         (ret-sym (if (string? name) (string->symbol name) name))
         (is-void (or (null? ret-type)
                      (and (pair? ret-type)
                           (eq? (car ret-type) 'void-type))))
         (ret-var (if is-void
                      '()
                      (list (list 'var1
                                  (list 'decl1 (list 'id ret-sym)
                                        (cast3c-convert-type ret-type)
                                        'none))))))
    (cons 'sequence (append param-vars ret-var (list cspc-body)))))

;; Build var1 nodes for parameters (type declarations for the pipeline).
;; Formals can be (formal "name" type) or (formal "name" dir type)
;; where dir is -, +, or +-.
(define (cast3c-build-param-var1s formals-node)
  (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
      (map (lambda (f)
             (let* ((fname (cadr f))
                    (rest (cddr f))
                    ;; Extract type: skip direction symbol if present
                    (ftype (cond
                            ((null? rest) (list 'integer #f #f '() '()))
                            ((and (symbol? (car rest))
                                  (memq (car rest) '(- + +-)))
                             (if (pair? (cdr rest)) (cadr rest)
                                 (list 'integer #f #f '() '())))
                            (else (car rest))))
                    (cspc-type (cast3c-convert-type ftype))
                    (sym (if (string? fname) (string->symbol fname) fname)))
               (list 'var1 (list 'decl1 (list 'id sym) cspc-type 'none))))
           (cdr formals-node))
      '()))

;; CHP-local procedure definitions (chp-proc-def) extracted from
;; the CHP body and pending compilation.
(define *chp-local-proc-defs* '())

;; Extract chp-task-def and chp-proc-def nodes from the CHP body, register them
;; in *the-func-tbl* for inlining by inline.scm, and return the
;; body with chp-task-def nodes stripped out.
(define (cast3c-register-and-strip-tasks! chp-body)
  (define (extract-tasks node)
    ;; Walk the CHP body tree collecting chp-task-def and chp-proc-def.
    (cond
     ((not (pair? node)) '())
     ((eq? (car node) 'chp-task-def) (list node))
     ((eq? (car node) 'chp-proc-def) (list node))
     (else (apply append (map extract-tasks (cdr node))))))

  (define (strip-tasks node)
    ;; Remove chp-task-def and chp-proc-def nodes from the tree.
    (cond
     ((not (pair? node)) node)
     ((eq? (car node) 'chp-task-def) #f)
     ((eq? (car node) 'chp-proc-def) #f)
     (else
      (let ((children (filter identity
                              (map strip-tasks (cdr node)))))
        (cons (car node) children)))))

  (let ((tasks (extract-tasks chp-body)))
    (if (null? tasks)
        chp-body
        (begin
          ;; Ensure func-tbl exists
          (if (not *the-func-tbl*)
              (begin
                (set! *the-funcs* '())
                (set! *the-func-tbl*
                      (make-object-hash-table
                       (lambda (x) (if (pair? x) (cadr x) ""))
                       '()))))
          ;; Register each task/procedure.
          ;; chp-proc-def: register as skeleton (not inlined)
          ;; chp-task-def: register with real body (inlined)
          (for-each
           (lambda (td)
             (let* ((is-proc (eq? (car td) 'chp-proc-def))
                    (name (cadr td))
                    (sym-name (if (string? name)
                                  (string->symbol name) name))
                    (formals-node (caddr td))
                    (ret-type-raw (cadddr td))
                    (body-raw (car (cddddr td)))
                    ;; Convert formals to cspc format
                    (cspc-formals
                     (if (and (pair? formals-node)
                              (eq? (car formals-node) 'formals))
                         (list (map (lambda (f)
                                     (let* ((fname (cadr f))
                                            (rest (cddr f))
                                            (dir (cond ((null? rest) 'in)
                                                       ((memq (car rest) '(- + +-))
                                                        (car rest))
                                                       (else 'in)))
                                            (ftype-raw (cond
                                                        ((null? rest) '())
                                                        ((memq (car rest) '(- + +-))
                                                         (if (pair? (cdr rest))
                                                             (cadr rest) '()))
                                                        (else (car rest))))
                                            ;; Port-type formals use a
                                            ;; placeholder type (they're
                                            ;; aliased, never copied).
                                            (is-port (and (pair? ftype-raw)
                                                          (eq? (car ftype-raw) 'port-type)))
                                            (cspc-type (cond
                                                        ((null? ftype-raw)
                                                         '(integer #f #f () ()))
                                                        (is-port
                                                         '(integer #f #f () ()))
                                                        (else
                                                         (cast3c-convert-type ftype-raw))))
                                            (sym (if (string? fname)
                                                     (string->symbol fname) fname))
                                            ;; Port-typed formals always use
                                            ;; inout (CBR alias) regardless
                                            ;; of declared direction.
                                            (cspc-dir (if is-port 'inout
                                                         (case dir
                                                           ((-) 'in)
                                                           ((+) 'out)
                                                           ((+-) 'inout)
                                                           (else 'in)))))
                                       (list 'decl1 (list 'id sym) cspc-type cspc-dir '())))
                                   (cdr formals-node)))
                         '(())))
                    ;; Convert return type
                    (is-void (or (null? ret-type-raw)
                                 (and (pair? ret-type-raw)
                                      (eq? (car ret-type-raw) 'void-type))))
                    (cspc-ret (if is-void '()
                                 (cast3c-convert-type ret-type-raw)))
                    ;; Convert task body through adapter.
                    ;; chp-task-def body is (chp-block (seq ...)) —
                    ;; unwrap the chp-block.
                    (inner-body (if (and (pair? body-raw)
                                        (eq? (car body-raw) 'chp-block))
                                   (cadr body-raw)
                                   body-raw))
                    (body-const (cast3c-substitute-constants inner-body))
                    (cspc-body (cast3c-convert-stmt body-const))
                    ;; Build the function entry for the func-tbl.
                    ;; Procedures: skeleton (procedure-skeleton) body
                    ;; Tasks: real body for inlining
                    (func-entry (if is-proc
                                    `(function ,sym-name ,cspc-formals
                                               ,cspc-ret
                                               (procedure-skeleton))
                                    `(function ,sym-name ,cspc-formals
                                               ,cspc-ret ,cspc-body))))
               (display (string-append "cast3c: registered "
                                       (if is-proc "procedure " "task ")
                                       name " in func-tbl"))
               (newline)
               (*the-func-tbl* 'add-entry! sym-name func-entry)))
           tasks)
          ;; Save chp-proc-def nodes for compilation by the
          ;; per-procedure compilation loop.
          (set! *chp-local-proc-defs*
                (filter (lambda (td) (eq? (car td) 'chp-proc-def))
                        tasks))
          ;; Return body with tasks/procs stripped
          (strip-tasks chp-body)))))

;; Extract PROCEDURE signatures from generated M3 text.
;; Finds lines starting with "PROCEDURE" and ending before "=",
;; and emits them with ";" instead of "=".
(define (cast3c-extract-proc-signatures proc-code)
  (define (find-proc-lines text)
    ;; Find each "PROCEDURE ... =" and extract the signature
    (let loop ((pos 0) (acc ""))
      (let ((idx (string-search-from text "PROCEDURE " pos)))
        (if (not idx)
            acc
            (let ((eq-idx (string-search-from text " =" idx)))
              (if (not eq-idx)
                  acc
                  (let ((sig (substring text idx eq-idx)))
                    (loop (+ eq-idx 2)
                          (string-append acc sig ";" dnl)))))))))
  (find-proc-lines proc-code))

;; String search helper — find substring starting from position.
;; Returns index or #f if not found.
(define (string-search-from text pattern start)
  (let ((tlen (string-length text))
        (plen (string-length pattern)))
    (let loop ((i start))
      (cond ((> (+ i plen) tlen) #f)
            ((string=? (substring text i (+ i plen)) pattern) i)
            (else (loop (+ i 1)))))))

;; ===================================================================
;; Lambda-lifting: captured variable analysis and transformation (#48)
;; ===================================================================
;;
;; CHP-3 procedures can reference process-level variables without
;; declaring them as formals.  Lambda-lifting transforms each
;; procedure to add captured variables as extra +- VAR formals,
;; and updates call sites to pass them.
;;
;; See cast3/doc/nested-procedures-plan.tex for full design.

;; Per-procedure capture table: ((name . (sym1 sym2 ...)) ...)
(define *procedure-captures* '())

;; Simple insertion sort for symbol lists (mscheme lacks sort).
(define (cast3c-sort-symbols syms)
  (define (insert x sorted)
    (cond ((null? sorted) (list x))
          ((string<? (symbol->string x) (symbol->string (car sorted)))
           (cons x sorted))
          (else (cons (car sorted) (insert x (cdr sorted))))))
  (let loop ((rest syms) (acc '()))
    (if (null? rest) acc
        (loop (cdr rest) (insert (car rest) acc)))))

;; Captured variable types: ((sym . type-sexp) ...)
(define *procedure-capture-types* '())

;; Collect process-level variable names and types from a sexp.
;; Returns alist of (sym . type-sexp).
(define (cast3c-collect-process-vars sexp)
  (let ((result '()))
    (define (walk node)
      (cond
        ((not (pair? node)) #f)
        ((memq (car node) '(var-decl var-decl-init))
         (let* ((name (cadr node))
                (sym (if (string? name) (string->symbol name) name))
                (ty (caddr node)))
           (if (not (assq sym result))
               (set! result (cons (cons sym ty) result)))))
        ((eq? (car node) 'var1)
         (let* ((decl (cadr node))
                (id (cadr (cadr decl)))  ;; (id sym)
                (sym (if (pair? id) (cadr id) id))
                (ty (caddr decl)))
           (if (not (assq sym result))
               (set! result (cons (cons sym ty) result)))))
        (else (for-each walk (cdr node)))))
    (walk sexp)
    result))

;; Extract formal parameter names from a formals node.
(define (cast3c-formal-names formals-node)
  (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
      (map (lambda (f)
             (let ((fn (cadr f)))
               (if (string? fn) (string->symbol fn) fn)))
           (cdr formals-node))
      '()))

;; Extract referenced identifiers from a procedure body.
;; Returns list of symbols.
(define (cast3c-body-refs body)
  (let ((refs '()))
    (define (walk node)
      (cond
        ((not (pair? node)) #f)
        ((memq (car node) '(ident named-type))
         (let ((n (cadr node)))
           (set! refs (cons (if (string? n) (string->symbol n) n) refs))))
        ((eq? (car node) 'id)
         (let ((n (cadr node)))
           (set! refs (cons (if (symbol? n) n (string->symbol n)) refs))))
        (else (for-each walk (cdr node)))))
    (walk body)
    (let loop ((r refs) (seen '()) (acc '()))
      (cond ((null? r) acc)
            ((memq (car r) seen) (loop (cdr r) seen acc))
            (else (loop (cdr r) (cons (car r) seen) (cons (car r) acc)))))))

;; Extract locally declared variable names from a procedure body.
(define (cast3c-body-locals body)
  (let ((locals '()))
    (define (walk node)
      (cond
        ((not (pair? node)) #f)
        ((memq (car node) '(var-decl var-decl-init))
         (let ((n (cadr node)))
           (set! locals (cons (if (string? n) (string->symbol n) n) locals))))
        ((eq? (car node) 'var1)
         (let* ((decl (cadr node))
                (id-node (cadr decl))
                (sym (if (and (pair? id-node) (eq? (car id-node) 'id))
                         (cadr id-node) id-node)))
           (set! locals (cons sym locals))))
        (else (for-each walk (cdr node)))))
    (walk body)
    locals))

;; Phase 1: compute captured variables for each procedure.
(define (cast3c-compute-captures! func-defs process-vars)
  (set! *procedure-captures* '())
  (set! *procedure-capture-types* '())
  (let ((proc-var-names (map car process-vars)))
    ;; Direct captures: free vars that are process-level.
    (for-each
     (lambda (fd)
       (let* ((name (get-func-def-name fd))
              (sym (if (string? name) (string->symbol name) name))
              (formals-node (get-func-def-formals fd))
              (body (get-func-def-body fd))
              (formal-names (cast3c-formal-names formals-node))
              (local-names (cast3c-body-locals body))
              (all-refs (cast3c-body-refs body))
              (bound (append formal-names local-names (list sym)))
              (free (filter (lambda (r) (not (memq r bound))) all-refs))
              (captures (filter (lambda (r) (memq r proc-var-names)) free))
              (sorted (cast3c-sort-symbols captures)))
         (set! *procedure-captures*
               (cons (cons name sorted) *procedure-captures*))))
     func-defs)
    ;; Record capture types.
    (for-each
     (lambda (pv) (set! *procedure-capture-types*
                        (cons pv *procedure-capture-types*)))
     process-vars)
    ;; Transitive closure: if A calls B and B captures v, A captures v too.
    (let iterate ((changed #t))
      (if changed
          (let ((new-changed #f))
            (for-each
             (lambda (fd)
               (let* ((name (get-func-def-name fd))
                      (body (get-func-def-body fd))
                      (my-captures (cdr (assoc name *procedure-captures*)))
                      (formal-names (cast3c-formal-names (get-func-def-formals fd)))
                      (local-names (cast3c-body-locals body))
                      (bound (append formal-names local-names
                                     (list (if (string? name)
                                               (string->symbol name) name)))))
                 ;; Find procedures called from this procedure's body.
                 (for-each
                  (lambda (called-name)
                    (let ((called-caps (assoc called-name *procedure-captures*)))
                      (if called-caps
                          (for-each
                           (lambda (v)
                             (if (and (not (memq v my-captures))
                                      (not (memq v bound))
                                      (memq v proc-var-names))
                                 (begin
                                   (set! my-captures
                                         (cast3c-sort-symbols (cons v my-captures)))
                                   (set! new-changed #t))))
                           (cdr called-caps)))))
                  (cast3c-called-procs body))
                 ;; Update captures.
                 (set-cdr! (assoc name *procedure-captures*) my-captures)))
             func-defs)
            (iterate new-changed))))))

;; Find procedure names called from a body (for transitive closure).
(define (cast3c-called-procs body)
  (let ((procs '()))
    (define (walk node)
      (cond
        ((not (pair? node)) #f)
        ((memq (car node) '(call proc-call))
         (let ((target (cadr node)))
           (set! procs (cons target procs))))
        (else (for-each walk (cdr node)))))
    (walk body)
    procs))

;; Phase 2a: extend formals with captured variables.
(define (cast3c-lift-formals fd captures)
  (let* ((formals-node (get-func-def-formals fd))
         (extra-formals
          (map (lambda (cap)
                 (let ((ty (cdr (assq cap *procedure-capture-types*))))
                   (list 'formal (symbol->string cap) '+- ty)))
               captures))
         (new-formals
          (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
              (append formals-node extra-formals)
              (cons 'formals extra-formals))))
    ;; Return modified func-def: (func-def name new-formals ret-type body ...)
    (cons (car fd) (cons (get-func-def-name fd) (cons new-formals (cdddr fd))))))

;; Phase 2b: update func-tbl skeleton with extended formals.
;; Skeleton format: (function sym-name formals ret-type body)
(define (cast3c-update-skeleton! proc-name new-formals)
  (let* ((sym (if (string? proc-name) (string->symbol proc-name) proc-name))
         (entry (*the-func-tbl* 'retrieve sym)))
    (if (not (eq? entry '*hash-table-search-failed*))
        ;; Replace formals (3rd element) in the skeleton.
        (let ((new-entry (list (car entry) (cadr entry) new-formals
                               (cadddr entry) (car (cddddr entry)))))
          (*the-func-tbl* 'add-entry! sym new-entry)))))

;; Phase 2c: rewrite call sites to pass captured variables.
(define (cast3c-rewrite-proc-calls tree)
  (cond
    ((not (pair? tree)) tree)
    ((memq (car tree) '(call proc-call))
     (let* ((target (cadr tree))
            (caps (assoc target *procedure-captures*)))
       (if (and caps (not (null? (cdr caps))))
           ;; Append captured variable references as extra actuals.
           (append tree
                   (map (lambda (sym) (list 'ident (symbol->string sym)))
                        (cdr caps)))
           tree)))
    (else (map cast3c-rewrite-proc-calls tree))))

;; Compile all CHP-3 procedure declarations in a sexp.
;; Returns accumulated M3 PROCEDURE text as a string.
(define (cast3c-compile-all-procedures sexp)
  ;; Clear procedure-signature import accumulator before compiling procedures.
  (set! *procedure-signature-imports* '())
  (let ((func-defs
         ;; Filter out func-defs with skeleton bodies (already
         ;; registered as skeletons, no body to compile).
         ;; Also filter out func-forwards (interface declarations,
         ;; no body).
         (filter (lambda (fd)
                   (let ((body (if (> (length fd) 4)
                                  (car (cdr (cdddr fd)))
                                  #f)))
                     (and body
                          (not (and (pair? body)
                                   (eq? (car body) 'procedure-skeleton))))))
                 (append (cast3c-extract-proc-defs sexp)
                         *chp-local-proc-defs*))))
    (set! *chp-local-proc-defs* '())  ;; consume them
    ;; Deduplicate by name — func-defs may appear in both interface
    ;; and module sections of the elaborated design.
    (let ((seen '()))
      (set! func-defs
            (filter (lambda (fd)
                      (let ((name (get-func-def-name fd)))
                        (if (member name seen)
                            #f
                            (begin (set! seen (cons name seen)) #t))))
                    func-defs)))
    (if (or (null? func-defs) (not (chp3-mode?)))
        ""
        (begin
        ;; Lambda-lifting: compute captures and transform procedures.
        (let ((process-vars (cast3c-collect-process-vars sexp)))
          (cast3c-compute-captures! func-defs process-vars)
          ;; Lift formals and update skeletons.
          (set! func-defs
                (map (lambda (fd)
                       (let* ((name (get-func-def-name fd))
                              (caps-entry (assoc name *procedure-captures*))
                              (caps (if caps-entry (cdr caps-entry) '())))
                         (if (null? caps) fd
                             (let ((lifted (cast3c-lift-formals fd caps)))
                               (cast3c-update-skeleton! name (get-func-def-formals lifted))
                               (display (string-append "cast3c: lambda-lift "
                                 name " captures "
                                 (number->string (length caps)) " var(s): "
                                 (stringify caps)))
                               (newline)
                               lifted))))
                     func-defs))
          ;; Rewrite call sites in all procedure bodies.
          (set! func-defs
                (map (lambda (fd)
                       (if (null? *procedure-captures*)
                           fd
                           (let* ((name (get-func-def-name fd))
                                  (body (get-func-def-body fd))
                                  (new-body (cast3c-rewrite-proc-calls body)))
                             (if (eq? body new-body) fd
                                 ;; Reconstruct func-def with new body
                                 (list (car fd)
                                       (get-func-def-name fd)
                                       (get-func-def-formals fd)
                                       (get-func-def-ret-type fd)
                                       new-body)))))
                     func-defs)))
        ;; Rewrite call sites in the process body (sexp) will happen
        ;; in the caller (cast3c-compile-sexp!) after this function returns.
        (let loop ((defs func-defs) (acc ""))
          (if (null? defs)
              acc
              (let* ((fd (car defs))
                     (name (get-func-def-name fd))
                     (formals-node-raw (get-func-def-formals fd))
                     ;; Resolve named types in formals so the pipeline sees
                     ;; concrete types (e.g., bits[32]) instead of (ident "word").
                     ;; This enables propose-types! to narrow temporaries
                     ;; derived from formal parameters.
                     (formals-node
                      (if (and (pair? formals-node-raw)
                               (eq? (car formals-node-raw) 'formals))
                          (cons 'formals
                            (map (lambda (f)
                                   ;; (formal "name" dir type) or (formal "name" type)
                                   (let* ((parts (cdr f))
                                          (n (length parts)))
                                     (if (>= n 2)
                                         (let* ((type-pos (- n 1))
                                                (raw-type (list-ref parts type-pos))
                                                (resolved (cast3c-convert-type raw-type)))
                                           (append (list 'formal)
                                                   (list-head parts type-pos)
                                                   (list resolved)))
                                         f)))
                                 (cdr formals-node-raw)))
                          formals-node-raw))
                     (ret-type (get-func-def-ret-type fd))
                     (body-raw (get-func-def-body fd))
                     (body-const (cast3c-substitute-constants body-raw))
                     (cspc-body (cast3c-convert-stmt body-const))
                     )
                ;; Initialize cspc for this unit
                (cast3c-init-globals! name)
                (set! *cellinfo* (list 'cellinfo name name '() '()))
                (set! *the-prt-tbl* (make-hash-table 1 atom-hash))
                ;; Re-register struct declarations (cleared by reset)
                (cast3c-register-structs-with-cspc!)
                ;; Flag for pass 7 semantic check
                (set! *compiling-procedure* name)
                ;; Parameters go in initvars so they're treated as
                ;; externally initialized (won't be patched to zero
                ;; by patch-uninitialized-uses in compile4!).
                (let ((param-names
                       (if (and (pair? formals-node)
                                (eq? (car formals-node) 'formals))
                           (map (lambda (f)
                                  (let ((fn (cadr f)))
                                    (if (string? fn) (string->symbol fn) fn)))
                                (cdr formals-node))
                           '())))
                  ;; Also add return variable to initvars so gen-decls
                  ;; keeps its declared type (must match procedure signature).
                  (let ((ret-sym (if (string? name)
                                     (string->symbol name) name)))
                    (set! *the-initvars*
                          (cons ret-sym param-names))))
                ;; Build program text: return-var decl + body
                (set! *the-text*
                      (simplify-stmt
                       (cast3c-build-proc-text
                        name formals-node ret-type cspc-body)))
                (set! text0 *the-text*)
                ;; Protect proc-call argument variables
                (let ((pcv (cast3c-extract-proc-call-vars *the-text*)))
                  (if (not (null? pcv))
                      (begin
                        (display (string-append "  proc-call vars: "
                                   (stringify pcv)))
                        (newline)
                        (set! *the-initvars*
                              (append *the-initvars* pcv)))))
                (display (string-append "cast3c: compiling procedure " name "..."))
                (newline)
                (let ((saved-pc-args
                       (cast3c-save-proc-call-args *the-text*)))
                  (compile1!)
                  (compile2!)
                  (compile3!)
                  ;; Protect proc-call vars from patch-uninitialized
                  (let ((pcv (cast3c-extract-proc-call-vars text3)))
                    (if (not (null? pcv))
                        (set! *the-initvars*
                              (append *the-initvars* pcv))))
                  (compile4!)
                  ;; Restore proc-call args before dead-code elimination
                  (if (not (null? saved-pc-args))
                      (set! text4
                            (cast3c-restore-proc-call-args
                             text4 saved-pc-args)))
                  ;; Skip compile5! (would delete return var assignment)
                  (set! text5 text4)
                  ;; Truncate non-integer constants before compile6!.
                  ;; fold-constants may produce 0.5 etc. from integer
                  ;; division via Scheme's /; interval analysis can't
                  ;; handle these.  Truncate to integer.
                  (set! text5 (cast3c-truncate-floats text5))
                  (if text5
                      (set! text5 (cast3c-insert-proc-call-temps text5)))
                  (compile6!)
                  (compile7!)
                  (compile8!)
                  (compile9!))
                ;; Boolean normalization for pipeline-generated guard vars.
                ;; Fix false outer implement-local-if guards.
                ;; The pipeline wraps procedure bodies in a guard that
                ;; gets assigned a TYPE expression (integer 0 0 () ())
                ;; instead of a boolean value.  Replace with 1.
                (if text9
                    'ok)  ;; cast3c-fix-outer-guard removed (issue #13)
                ;; Emit M3 PROCEDURE
                (let ((m3-text (do-m3-procedure! name formals-node ret-type)))
                  (display (string-append "cast3c: procedure " name " compiled"))
                  (newline)
                  (set! *compiling-procedure* #f)
                  (cast3c-reset-compile-state!)
                  (loop (cdr defs) (string-append acc m3-text dnl))))))))))


(define (cast3c-compile-sexp! sexp)
  ;; sexp is a (cast3-file ...) from cast3fe

  ;; Step 0: Task inlining is handled at Step 1a by
  ;; cast3c-register-and-strip-tasks! which registers tasks in
  ;; *the-func-tbl* for inlining by cspc's inline.scm.
  (let ((sexp sexp))

  ;; Step 0a: Register constants (const-def) and substitute references.
  (cast3c-register-constants! sexp)
  (let ((sexp (if (null? *cast3c-constants*)
                  sexp
                  (cast3c-substitute-constants sexp))))
  ;; Step 0a2: Register and inline function calls.
  ;; Extract func-def nodes and inline (call ...) at call sites.
  (cast3c-register-procs! sexp)
  (let ((sexp (if (null? *cast3c-proc-table*)
                  sexp
                  (cast3c-inline-func-calls sexp))))

  ;; Step 0b: Process type definitions (Phase E).
  ;; Don't reset if design-level types are already registered
  ;; (topology driver pre-registers them).
  (cast3c-process-type-defs! sexp)

  ;; Step 0b2: Register record types with cspc.
  ;; Must happen after cast3c-process-type-defs! (which populates
  ;; *cast3c-record-types*) and before the pipeline runs (which needs
  ;; *the-struct-tbl* for derive-type on member-access expressions).
  (if (not (null? *cast3c-record-types*))
      (cast3c-register-structs-with-cspc!))

  ;; Step 0c: Substitute enum-value references.  After type-defs are
  ;; processed, *cast3c-enum-types* knows every enum member's encoded
  ;; integer value.  Replace bare (ident "OP_SPECIAL") refs in the body
  ;; with (int-lit 0) etc. so cspc sees concrete numeric constants.
  ;; This is what allows MIPS specs to use enum representations rather
  ;; than 85 const declarations.
  (let ((sexp (cast3c-substitute-enum-refs sexp)))

  ;; Step 1: Extract process info
  (let* ((info (cast3c-extract-process sexp))
         (proc-name (car info))
         (ports (cadr info))
         (chp-body (caddr info))
         (ext-binding (cadddr info)))

    (display (string-append "cast3c: compiling " proc-name))
    (newline)

    ;; Library module (procedures only, no CHP body):
    ;; Compile procedures and emit M3 module with just PROCEDUREs.
    (if (not chp-body)
        (let ((proc-code (cast3c-compile-all-procedures sexp)))
          (if (> (string-length proc-code) 0)
              (begin
                ;; Write a standalone M3 module
                (system (string-append "mkdir -p " (build-dir)))
                (let* ((root (m3-ident (string->symbol proc-name)))
                       (m3fn (string-append (build-dir) root ".m3"))
                       (i3fn (string-append (build-dir) root ".i3")))
                  ;; Module file
                  (call-with-output-file m3fn
                    (lambda (p)
                      (display (string-append
                                "MODULE " root ";" dnl dnl
                                "IMPORT Word;" dnl dnl
                                proc-code dnl
                                "BEGIN END " root "." dnl) p)))
                  ;; Interface file with procedure signatures.
                  ;; Extract PROCEDURE headers from proc-code
                  ;; (each starts with "PROCEDURE" and ends before "=")
                  (let ((sigs (cast3c-extract-proc-signatures proc-code)))
                    (call-with-output-file i3fn
                      (lambda (p)
                        (display (string-append
                                  "INTERFACE " root ";" dnl
                                  "IMPORT Word;" dnl dnl
                                  sigs dnl
                                  "END " root "." dnl) p))))
                  (display (string-append
                             "cast3c: library module " proc-name
                             " compiled (" root ".m3)"))
                  (newline)))
              (display (string-append
                         "cast3c: library module " proc-name
                         " has no procedures")))
          'ok)

    ;; CHP-3 mode: external process -- bypass cspc pipeline.
    (if (and ext-binding (chp3-mode?))
        (begin
          (cast3c-compile-external-process! proc-name ports ext-binding)
          (display (string-append "cast3c: external process "
                                  proc-name " compiled"))
          (newline)
          'ok)

    ;; Normal CHP process -- full cspc compilation pipeline.
    (begin

    ;; Step 1a: Register/strip CHP-local tasks and procedures.
    ;; Must run before Step 1b so chp-proc-def nodes are available
    ;; for the per-procedure compilation loop.
    (let ((chp-body (cast3c-register-and-strip-tasks! chp-body)))

    ;; Step 1b: Compile CHP-3 procedure declarations.
    ;; Each procedure body is compiled as a separate cspc compilation
    ;; unit (see procedure-compilation.tex, Section 2).
    ;; Includes both module-level func-def AND chp-local chp-proc-def.
    (let ((proc-code (cast3c-compile-all-procedures sexp)))

      ;; Step 2: Initialize cspc globals
      (cast3c-init-globals! proc-name)

      ;; Step 3: Build cellinfo
      (set! *cellinfo* (cast3c-build-cellinfo proc-name ports))

      ;; Step 3b: Rewrite process body call sites for lambda-lifting.
      ;; If any procedures captured process-level variables, the
      ;; call sites must pass them as extra actuals.
      (if (not (null? *procedure-captures*))
          (set! chp-body (cast3c-rewrite-proc-calls chp-body)))

      ;; Step 4: Convert CHP body via adapter (cast3c- prefix).
      (let ((cspc-body (cast3c-convert-stmt chp-body)))
        (display "cast3c: adapter conversion complete")
        (newline)

        ;; Step 5: Set up program text
        ;; Prepend structdecl nodes for record types so codegen-m3's
        ;; find-structdecls can find them in the compiled blocks.
        (let ((struct-decls
               (map (lambda (entry)
                      (let* ((name (car entry))
                             (sym-name (if (string? name) (string->symbol name) name))
                             (fields (cdr entry)))
                        (cons 'structdecl
                              (cons sym-name
                                    (map (lambda (f)
                                           (let* ((fname (car f))
                                                  (ftype (if (> (length f) 3) (cadddr f)
                                                            (list 'integer #f #f (caddr f) '()))))
                                             (list 'decl1
                                                   (list 'id (if (string? fname)
                                                                 (string->symbol fname) fname))
                                                   ftype
                                                   'none
                                                   '())))
                                         fields)))))
                    *cast3c-record-types*)))
          (set! cspc-body
                (if (null? struct-decls)
                    cspc-body
                    (cons 'sequence (append struct-decls (list cspc-body))))))
        (set! *the-text* (simplify-stmt cspc-body))
        ;; Remove initialization assignments for proc-call VAR args.
        ;; Extract proc-call vars NOW (before Step 5b) so we know
        ;; which variables to protect from constant folding.
        (if (chp3-mode?)
            (let ((pcv (cast3c-extract-proc-call-vars *the-text*)))
              (if (pair? pcv)
                  (begin
                    (set! *the-initvars* (append *the-initvars* pcv))
                    ;; Collect boolean/enum guard vars from text
                    (set! *cast3c-guard-vars* '())
                    (cast3c-collect-guard-vars *the-text*)
                    (set! *the-text*
                          (cast3c-remove-initvar-assigns *the-text*))))))
        ;; Fix TYPE-as-value in implement-local-if guards.
        (if (chp3-mode?)
            'ok)  ;; cast3c-fix-outer-guard removed (issue #13)
        (set! text0 *the-text*)

        (display "cast3c: text0 set, ready to compile")
        (newline)

        ;; Step 5b: Protect proc-call argument variables from
        ;; patch-uninitialized-uses.  Variables passed to proc-call
        ;; are VAR/out parameters — they must remain as designators,
        ;; not be replaced with literal 0.
        (if (chp3-mode?)
            (let ((proc-call-vars (cast3c-extract-proc-call-vars *the-text*)))
              (if (not (null? proc-call-vars))
                  (begin
                    (set! *the-initvars*
                          (append *the-initvars* proc-call-vars))
                    (display (string-append "cast3c: protected "
                               (number->string (length proc-call-vars))
                               " proc-call vars: "
                               (stringify proc-call-vars)))
                    (newline)))))

        ;; Step 6: Run the 9-pass pipeline.
        ;; In CHP-3 mode, run passes individually so we can protect
        ;; proc-call argument variables between compile3! and compile4!.
        ;; compile4!'s patch-uninitialized-uses must not replace variables
        ;; that appear as proc-call arguments with literal 0.
        (display "cast3c: running compile!...")
        (newline)
        (if (chp3-mode?)
            (let ((saved-proc-calls
                   (cast3c-save-proc-call-args *the-text*)))
              (compile1!)
              (compile2!)
              ;; CHP-3: add (else skip) to single-arm local-ifs.
              ;; Fix implement-local-if TYPE-as-value guards BEFORE
              ;; fold-constants (compile3!) folds them to 0.
              ;; cast3c-fix-outer-guard removed (issue #13)
              (compile3!)
              ;; Protect proc-call vars from patch-uninitialized-uses
              (let ((pcv (cast3c-extract-proc-call-vars text3)))
                (if (not (null? pcv))
                    (set! *the-initvars*
                          (append *the-initvars* pcv))))
              (compile4!)
              ;; Restore proc-call arguments BEFORE compile5! (dead-code
              ;; elimination) — otherwise compile5! removes var1 declarations
              ;; for variables it thinks are unused.
              (if (not (null? saved-proc-calls))
                  (begin
                    (set! text4
                          (cast3c-restore-proc-call-args
                           text4 saved-proc-calls))
                    (display "cast3c: restored proc-call arguments")
                    (newline)))
              ;; Fix false implement-local-if guards BEFORE compile5!
              ;; (dead-code elimination).  The pipeline assigns TYPE
              ;; expressions to guards, making them false → compile5!
              ;; removes the guard body as dead code.
              ;; cast3c-fix-outer-guard removed (issue #13)
              (compile5!)
              (if text5
                  (set! text5 (cast3c-insert-proc-call-temps text5)))
              (compile6!)
              (compile7!)
              (compile8!)
              (compile9!)
              ;; Step 6.1: Override proposed types for ARRAY VAR-param
              ;; variables with their declared element types.
              ;; Scalars use pipeline-proposed types (both caller and
              ;; callee agree).  Arrays need the declared element type
              ;; because smush-type uses the proposed element type
              ;; which may differ from the procedure formal.
              (if *proposed-types*
                  (let ((var1s (apply append
                                (map (curry1 find-stmts 'var1) text9)))
                        (pcv (or *the-initvars* '())))
                    (for-each
                     (lambda (v1)
                       (let* ((id (get-var1-id v1))
                              (decl-type (get-var1-type v1)))
                         (if (and (member id pcv)
                                  (pair? decl-type)
                                  (eq? (car decl-type) 'array))
                             (let ((elem (caddr decl-type)))
                               (if (and (integer-type? elem)
                                        (number? (cadddr elem)))
                                   (*proposed-types*
                                    'update-entry! id elem))))))
                     var1s))))
            (compile!))

        (display "cast3c: compile! complete")
        (newline)

        ;; Fix false implement-local-if guards in main process.
        ;; cast3c-fix-outer-guard removed (issue #13)

        ;; Step 6a: CHP-3 boolean normalization (post-compile!).
        ;; The pipeline generates (boolean #f) typed variables for
        ;; comparison results and implement-local-if guards.  These
        ;; Step 6b: Re-register struct declarations.
        ;; compile! (passes.scm compile5!) overwrites *the-struct-decls*
        ;; with find-structdecls, which finds nothing since we don't emit
        ;; structure-decl nodes in the program text.  Re-populate from
        ;; the cast3c record registry.
        (cast3c-register-structs-with-cspc!)

        ;; Step 7: Ensure build directory exists
        (system (string-append "mkdir -p " (build-dir)))

        ;; Step 8: Generate M3 code.
        ;; Pass procedure signatures to do-m3! via global so the
        ;; interface can export them.
        (set! *procedure-interface-sigs*
              (if (> (string-length proc-code) 0)
                  (cast3c-extract-proc-signatures proc-code)
                  ""))
        (display "cast3c: running do-m3!...")
        (newline)
        (do-m3!)

        ;; Step 9: Insert procedure declarations into the main .m3 file.
        ;; In CHP-3 mode, procedures are called via real M3 PROCEDURE calls
        ;; (not inlined). They must appear in the same MODULE as the Worker
        ;; that calls them — BEFORE the Worker's DoStep procedure.
        (if (and (chp3-mode?) (> (string-length proc-code) 0))
            (let* ((root (m3-ident (string->symbol proc-name)))
                   (m3fn (string-append (build-dir) root ".m3"))
                   (m3text (cast3c-read-file m3fn))
                   ;; Insert procedures before the first PROCEDURE declaration
                   ;; (which is the Worker's block procedure)
                   (insert-point (cast3c-find-first-procedure m3text))
                   (new-m3text
                    (if insert-point
                        (string-append
                         (substring m3text 0 insert-point)
                         "(* === CHP-3 compiled procedures === *)"
                         dnl
                         proc-code
                         dnl
                         (substring m3text insert-point (string-length m3text)))
                        ;; Fallback: append before BEGIN END
                        (let ((end-pos (cast3c-find-begin-end m3text)))
                          (if end-pos
                              (string-append
                               (substring m3text 0 end-pos)
                               proc-code dnl
                               (substring m3text end-pos (string-length m3text)))
                              m3text)))))
              (call-with-output-file m3fn
                (lambda (p) (display new-m3text p)))
              (display (string-append "cast3c: injected "
                         (number->string (cast3c-count-procedures proc-code))
                         " procedures into " m3fn))
              (newline))
            ;; FCSP mode or no procedures: write to companion file (legacy)
            (if (> (string-length proc-code) 0)
                (let* ((root (m3-ident (string->symbol proc-name)))
                       (pfn  (string-append (build-dir) root "_procs.m3"))
                       (pwr  (FileWr.Open pfn)))
                  (Wr.PutText pwr
                    (string-append
                     "MODULE " root "_procs;" dnl
                     dnl
                     "IMPORT Word;" dnl
                     dnl
                     proc-code
                     dnl
                     "BEGIN END " root "_procs." dnl))
                  (Wr.Close pwr)
                  (display (string-append "cast3c: procedures written to " pfn))
                  (newline))))

        ;; Step 10: Patch .imports and .i3 for ALL UIntN types.
        ;; Must run AFTER procedure injection (step 9) so procedure
        ;; types are included in the scan.
        ;; Patch .i3 IMPORT lines for procedure types.
        ;; .i3 imports now tracked properly via *procedure-signature-imports*
        ;; merged into the .i3 IMPORT list in do-m3! (codegen-m3.scm).

        (display (string-append "cast3c: M3 code generated for " proc-name))
        (newline)
        'ok))))))))))))  ;; closes nested lets + define


;; ===================================================================
;; 4a. External process compilation (CHP-3 mode only)
;; ===================================================================
;;
;; When a module reveals an external process:
;;   reveal T = external process = scheme "entry-name";
;; the parser emits:
;;   (reveal "T" (external-process (binding "scheme" "entry-name")))
;;
;; Instead of running the cspc pipeline, we generate M3 code that:
;;   1. Creates a CastProcess.PortTable from the port signature
;;   2. Wraps each CspChannel port as a CastProcess.Port
;;   3. Calls the foreign entry point with the port table
;;   4. Registers as a Process.Frame for the scheduler
;;
;; For Scheme entry points, the generated code uses mscheme to
;; look up the named procedure and invoke it.

(define (cast3c-compile-external-process! proc-name ports ext-binding)
  (let* ((lang       (cadr ext-binding))
         (entry-name (caddr ext-binding))
         (root       (m3-ident (string->symbol proc-name)))
         (NL         dnl))

    ;; Ensure build directory
    (system (string-append "mkdir -p " (build-dir)))

    ;; Generate .i3 — the interface declares the process type
    (let ((i3fn (string-append (build-dir) root ".i3"))
          (m3fn (string-append (build-dir) root ".m3")))

      ;; --- Interface file ---
      (let ((iwr (FileWr.Open i3fn)))
        (Wr.PutText iwr
          (string-append
           "(* Generated by cast3c — external process wrapper *)" NL
           "INTERFACE " root ";" NL
           NL
           "IMPORT CspCompiledProcess AS Process;" NL
           NL
           "TYPE T <: Process.Frame;" NL
           NL
           "PROCEDURE New () : T;" NL
           NL
           "END " root "." NL))
        (Wr.Close iwr))

      ;; --- Module file ---
      (let ((mwr (FileWr.Open m3fn)))
        (Wr.PutText mwr
          (string-append
           "(* Generated by cast3c — external process wrapper *)" NL
           "(* External binding: " lang " \"" entry-name "\" *)" NL
           "MODULE " root ";" NL
           NL
           "(* NOTE: external process codegen is a stub. *)" NL
           "(* CspSend/CspRecv do not exist; channel ops use the *)" NL
           "(* generic Channel(Type).SendDynamic/RecvDynamic. *)" NL
           "(* This code needs CastPort and the scheduler bridge. *)" NL
           "IMPORT CspCompiledProcess AS Process;" NL
           "IMPORT CspChannel;" NL
           "IMPORT CastPort, CastObject, CastProcess;" NL
           "IMPORT AtomCastPortTbl, Atom;" NL
           "IMPORT Thread;" NL))

        ;; For Scheme entry points, import mscheme
        (if (equal? lang "scheme")
            (Wr.PutText mwr
              (string-append
               "IMPORT SchemeEnvironment, SchemeObject, SchemeApply;" NL)))

        (Wr.PutText mwr (string-append NL))

        ;; Reveal T
        (Wr.PutText mwr
          (string-append
           "REVEAL" NL
           "  T = Process.Frame BRANDED \"" root "\" OBJECT" NL))

        ;; One channel field per port
        (for-each
         (lambda (port)
           (let ((pname (cadr port)))
             (Wr.PutText mwr
               (string-append
                "    " pname "_ch : CspChannel.T := NIL;" NL))))
         ports)

        (Wr.PutText mwr
          (string-append
           "  OVERRIDES" NL
           "    run := Run;" NL
           "  END;" NL
           NL))

        ;; Port name atoms
        (for-each
         (lambda (port)
           (let ((pname (cadr port)))
             (Wr.PutText mwr
               (string-append
                "VAR " pname "_atom := Atom.FromText(\"" pname "\");" NL))))
         ports)

        (Wr.PutText mwr (string-append NL))

        ;; New constructor
        (Wr.PutText mwr
          (string-append
           "PROCEDURE New () : T =" NL
           "  BEGIN" NL
           "    RETURN NEW(T);" NL
           "  END New;" NL
           NL))

        ;; Run method — the process body
        ;; For Scheme: look up the named procedure in the Scheme
        ;; environment and call it with each port channel as arguments.
        (Wr.PutText mwr
          (string-append
           "PROCEDURE Run (self : T) =" NL))

        (cond
         ((equal? lang "scheme")
          ;; Scheme entry: call the Scheme procedure with port channels
          (Wr.PutText mwr
            (string-append
             "  VAR proc : SchemeObject.T;" NL
             "  BEGIN" NL
             "    proc := SchemeEnvironment.Lookup(\"" entry-name "\");" NL
             "    SchemeApply.Apply1(proc, self);" NL
             "    (* The Scheme procedure uses CspSend/CspRecv *)" NL
             "    (* directly on self's channel fields. *)" NL
             "  END Run;" NL
             NL)))
         (else
          ;; Generic external: just call a named M3 procedure.
          ;; The binding target is "Module.Procedure".
          (Wr.PutText mwr
            (string-append
             "  BEGIN" NL
             "    (* External process body: " lang " \"" entry-name "\" *)" NL
             "    (* M3 binding: the implementation must match *)" NL
             "    (* CastProcess.Entry signature. *)" NL
             "    Process.Crash(\"external process not yet linked: "
                               entry-name "\");" NL
             "  END Run;" NL
             NL))))

        ;; Module body
        (Wr.PutText mwr
          (string-append
           "BEGIN" NL
           "END " root "." NL))

        (Wr.Close mwr))

      ;; Write m3makefile for this external process module
      (let ((mkfn (string-append (build-dir) "m3makefile")))
        (let ((mkwr (FileWr.Open mkfn)))
          (Wr.PutText mkwr
            (string-append
             "import(\"libm3\")" NL
             "import(\"csplib\")" NL
             NL
             "Module(\"" root "\")" NL
             NL
             "program(\"" root "\")" NL))
          (Wr.Close mkwr)))

      (display (string-append "cast3c: external process .i3/.m3 written to "
                              (build-dir)))
      (newline))))


;; ===================================================================
;; 5. User-facing entry points
;; ===================================================================

;; Compile from a pre-parsed S-expression file.
;;
;; If the file contains generic-* + interface-inst declarations, expand
;; them into concrete (interface ...)/(module ...) pairs first (via
;; cast3c-generics.scm).  Each concrete module gets compiled in turn so
;; that a file like `Buf(8), Buf(16), Buf(32)` emits Buf8, Buf16, Buf32
;; separately.  Files without generics go through the normal single-
;; module path unchanged.
(define (cast3c-compile-file! cast3-sexp-file)
  (display (string-append "cast3c: reading " cast3-sexp-file))
  (newline)
  (let* ((sexp (call-with-input-file cast3-sexp-file read))
         (has-generics (cast3c-sexp-has-generics? sexp)))
    (if has-generics
        (cast3c-compile-generics-file! sexp)
        (cast3c-compile-sexp! sexp))))

;; Detect whether a cast3-file sexp contains any generic or instance
;; declarations.  If so, we route through the generics expander.
(define (cast3c-sexp-has-generics? sexp)
  (and (pair? sexp)
       (eq? (car sexp) 'cast3-file)
       (let loop ((decls (cdr sexp)))
         (cond
           ((null? decls) #f)
           ((and (pair? (car decls))
                 (memq (car (car decls))
                       '(generic-interface generic-module interface-inst)))
            #t)
           (else (loop (cdr decls)))))))

;; Expand generics, then compile each resulting concrete module.
;; Collects emitted module names for reporting.
(define (cast3c-compile-generics-file! sexp)
  (display "cast3c: expanding generics...") (newline)
  (let* ((expanded (cast3c-expand-generics sexp))
         (decls    (cdr expanded))
         (modules  (filter (lambda (d)
                             (and (pair? d) (eq? (car d) 'module)))
                           decls))
         (count    (length modules)))
    (display (string-append
              "cast3c: expanded to " (number->string count)
              " concrete module(s)"))
    (newline)
    (for-each
     (lambda (mod)
       (let ((mod-name (cadr mod)))
         (display (string-append "cast3c: compiling " mod-name))
         (newline)
         ;; Wrap the single module (with all its matching concrete
         ;; interfaces + any type-def/const-def decls) as a cast3-file
         ;; so the existing pipeline sees exactly what it expects.
         (let ((wrapper (cast3c-wrap-module-as-file mod expanded)))
           (cast3c-compile-sexp! wrapper))))
     modules)))

;; Build a (cast3-file ...) containing a single module + the matching
;; concrete interface (if any) + all shared declarations (type-def,
;; const-def, func-def, task-def).  Skips other modules so that
;; cast3c-extract-process returns the one we want.
(define (cast3c-wrap-module-as-file mod full-file)
  (let* ((mod-name (cadr mod))
         (decls    (cdr full-file))
         (iface    (let loop ((rest decls))
                     (cond
                       ((null? rest) #f)
                       ((and (pair? (car rest))
                             (eq? (car (car rest)) 'interface)
                             (equal? (cadr (car rest)) mod-name))
                        (car rest))
                       (else (loop (cdr rest))))))
         ;; Include ALL interfaces (not just the matching one) so
         ;; that qualified constant references like `Width.W` can be
         ;; resolved by cast3c-register-constants! even when they
         ;; come from a DIFFERENT interface in the same file.
         (all-ifaces (filter
                      (lambda (d)
                        (and (pair? d) (eq? (car d) 'interface)))
                      decls))
         (shared   (filter
                    (lambda (d)
                      (and (pair? d)
                           (memq (car d)
                                 '(type-def const-def func-def task-def))))
                    decls)))
    (append (list 'cast3-file)
            shared
            all-ifaces
            (list mod))))

;; Compile by process name (looks for <name>.sexp)
(define (cast3c-compile! proc-name)
  (let ((filename (string-append proc-name ".sexp")))
    (display (string-append "cast3c: reading " filename))
    (newline)
    (let ((sexp (call-with-input-file filename read)))
      (cast3c-compile-sexp! sexp))))

;; Compile from a .cast3 source file (requires cast3fe)
(define (cast3c-compile-cast3! cast3-file)
  (let* ((m3u *m3utils*)
         (raw (run-command (string-append m3u "/m3arch.sh")))
         (tgt (substring raw 0 (- (string-length raw) 1)))
         (fe  (string-append m3u "/cast3/parse/" tgt "/cast3fe"))
         (tmp "/tmp/cast3c-parse-output.sexp")
         (cmd (string-append fe " " cast3-file " > " tmp))
         (ret (system cmd)))
    (if (not (= ret 0))
        (error (string-append "cast3fe failed (exit "
                              (number->string ret) ")")))
    (cast3c-compile-file! tmp)))

;; Multi-process design compilation: cast3c-compile-design! is
;; defined in cast3c-topology.scm (takes a flat-design sexp).
;; cast3c-compile-design-file! (also in topology) takes a filename.


;; ===================================================================
;; 6. Multi-file compilation
;; ===================================================================
;;
;; cast3c-compile-multifile! takes a root .cast3 file, demand-loads
;; all imported files, flattens them into a single (cast3-file ...)
;; S-expression (resolving qualified references, expanding generics
;; and set-member), and compiles via cast3c-compile-sexp!.
;;
;; This implements Option A from cast3/doc/multifile-compilation-plan.md.

;; --- State ---

(define *mf-parse-cache* '())      ;; alist: name → sexp
(define *mf-intf-names*  '())      ;; list of known interface names
(define *mf-const-table* '())      ;; alist: name → value-sexp
(define *mf-set-table*   '())      ;; alist: name → list of member strings
(define *mf-fe-path*     #f)       ;; path to cast3fe binary

;; --- Path utilities ---

(define (mf-path-directory path)
  ;; "/foo/bar/baz.cast3" → "/foo/bar"
  (let ((chars (string->list path)))
    (let loop ((i (- (length chars) 1)))
      (cond
       ((< i 0) ".")
       ((char=? (list-ref chars i) #\/)
        (list->string
         (let take ((j 0) (acc '()))
           (if (>= j i) (reverse acc)
               (take (+ j 1) (cons (list-ref chars j) acc))))))
       (else (loop (- i 1)))))))

(define (mf-name-to-snake name)
  ;; "MipsTypes" → "mips_types", "ArithOps" → "arith_ops"
  (let* ((chars (string->list name))
         (len (length chars)))
    (let loop ((i 0) (acc '()))
      (if (>= i len)
          (list->string (reverse acc))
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
                 (need-sep (and is-upper (> i 0)
                                (or prev-lower
                                    (and prev-upper next-lower)))))
            (if need-sep
                (loop (+ i 1) (cons lower (cons #\_ acc)))
                (loop (+ i 1) (cons lower acc))))))))

;; --- Parse & find ---

(define (mf-parse path)
  ;; Parse a .cast3 file via cast3fe, return S-expression
  (let* ((tmp (string-append "/tmp/mf-parse-" (number->string (length *mf-parse-cache*)) ".sexp"))
         (cmd (string-append *mf-fe-path* " " path " > " tmp " 2>/dev/null"))
         (ret (system cmd)))
    (if (not (= ret 0))
        (error (string-append "cast3c-multifile: parse failed for " path)))
    (call-with-input-file tmp read)))

(define (mf-find-file name search-path)
  ;; Try to find a .cast3 file for the given interface/module name.
  ;; Tries: snake_case.cast3, PascalCase.cast3, lowercase.cast3
  (let* ((snake (string-append (mf-name-to-snake name) ".cast3"))
         (exact (string-append name ".cast3"))
         (lower (string-append (list->string
                  (map (lambda (c)
                         (if (and (char>=? c #\A) (char<=? c #\Z))
                             (integer->char (+ (char->integer c) 32))
                             c))
                       (string->list name))) ".cast3")))
    (let try-names ((names (list snake exact lower)))
      (if (null? names) #f
          (let try-dirs ((dirs search-path))
            (if (null? dirs)
                (try-names (cdr names))
                (let ((path (string-append (car dirs) "/" (car names))))
                  (if (= (system (string-append "test -f " path)) 0)
                      path
                      (try-dirs (cdr dirs))))))))))

;; --- Import resolution ---

(define (mf-extract-imports sexp)
  ;; Extract all import names from a (cast3-file ...) sexp.
  ;; Walks into interface and module declarations to find:
  ;;   (import "X") — regular import
  ;;   (interface-inst "Alias" "GenericName" ...) — generic source
  (let ((imports '()))
    (define (walk node)
      (if (pair? node)
          (case (car node)
            ((import)
             (let ((imp-name (cadr node)))
               (cond
                ((string? imp-name)
                 (set! imports (cons imp-name imports)))
                ;; Parser produces (import (ident "FPAddSP")) or (import (id sym))
                ((and (pair? imp-name) (eq? (car imp-name) 'ident)
                      (string? (cadr imp-name)))
                 (set! imports (cons (cadr imp-name) imports)))
                ((and (pair? imp-name) (eq? (car imp-name) 'id)
                      (symbol? (cadr imp-name)))
                 (set! imports (cons (symbol->string (cadr imp-name)) imports))))))
            ;; (from-import (ident "Module") "name1" "name2" ...)
            ((from-import)
             (let ((mod-ref (cadr node)))
               (cond
                ((string? mod-ref)
                 (set! imports (cons mod-ref imports)))
                ((and (pair? mod-ref) (memq (car mod-ref) '(ident id)))
                 (let ((n (cadr mod-ref)))
                   (set! imports (cons (if (symbol? n) (symbol->string n) n)
                                       imports)))))))
            ((interface-inst)
             ;; The generic name can be:
             ;; - a string (old format)
             ;; - (instantiated-type (ident "Name") ...)
             (let ((gen (caddr node)))
               (cond
                ((string? gen)
                 (set! imports (cons gen imports)))
                ((and (pair? gen)
                      (eq? (car gen) 'instantiated-type)
                      (pair? (cadr gen))
                      (memq (car (cadr gen)) '(ident id)))
                 (let ((n (cadr (cadr gen))))
                   (set! imports (cons (if (symbol? n) (symbol->string n) n) imports)))))))
            ((interface generic-interface module generic-module)
             (for-each walk (cdr node)))
            (else #f))))
    (if (and (pair? sexp) (eq? (car sexp) 'cast3-file))
        (for-each walk (cdr sexp)))
    (reverse imports)))

(define (mf-load-imports! sexp search-path loading)
  ;; Recursively demand-load all imports from a parsed file.
  ;; Adds entries to *mf-parse-cache*.
  (let ((imports (mf-extract-imports sexp)))
    (for-each
     (lambda (name)
       ;; Skip if already loaded or currently loading (cycle)
       (if (and (not (assoc name *mf-parse-cache*))
                (not (member name loading)))
           (let ((path (mf-find-file name search-path)))
             (if path
                 (begin
                   (display (string-append "cast3c-multifile: loading " name
                                           " from " path))
                   (newline)
                   (let ((imported-sexp (mf-parse path)))
                     (set! *mf-parse-cache*
                           (cons (cons name imported-sexp) *mf-parse-cache*))
                     ;; Recurse: load this file's imports too
                     (mf-load-imports! imported-sexp search-path
                                       (cons name loading))))
                 ;; Not found — might be an interface-inst alias, not an error
                 #f))))
     imports)))

;; --- Const/set tables ---

(define (mf-build-tables! files)
  ;; Build *mf-const-table*, *mf-set-table*, and *mf-intf-names*
  ;; from all parsed files.
  (set! *mf-const-table* '())
  (set! *mf-set-table*   '())
  (set! *mf-intf-names*  '())
  (for-each
   (lambda (file-entry)
     (let ((sexp (if (pair? (cdr file-entry)) (cdr file-entry) file-entry)))
       (if (and (pair? sexp) (eq? (car sexp) 'cast3-file))
           (for-each
            (lambda (decl)
              (if (pair? decl)
                  (case (car decl)
                    ((interface generic-interface)
                     (let ((name (cadr decl)))
                       (if (not (member name *mf-intf-names*))
                           (set! *mf-intf-names* (cons name *mf-intf-names*)))
                       ;; Extract const-defs from interface body
                       (for-each
                        (lambda (item)
                          (if (and (pair? item) (memq (car item) '(const-def const)))
                              (let* ((raw-cname (cadr item))
                                     (cname (if (and (pair? raw-cname) (eq? (car raw-cname) 'id))
                                                (let ((nn (cadr raw-cname)))
                                                  (if (symbol? nn) (symbol->string nn) nn))
                                                raw-cname))
                                     (cval  (caddr item)))
                                (set! *mf-const-table*
                                      (cons (cons cname cval) *mf-const-table*))
                                ;; Check if it's a set-literal
                                (if (and (pair? cval) (eq? (car cval) 'set-literal))
                                    (set! *mf-set-table*
                                          (cons (cons cname (cddr cval))
                                                *mf-set-table*))))))
                        (cddr decl))))
                    (else #f))))
            (cdr sexp)))))
   files))

;; --- Merging ---

(define (mf-extract-intf-body-decls sexp)
  ;; Extract type-defs, const-defs, func-forwards from all interfaces.
  ;; Skip import, type-opaque, proc-forward, func-forward (forwards
  ;; are declarations, not definitions — we get the defs from modules).
  ;; We DO include type-def, const-def, func-forward.
  (let ((decls '()))
    (define (extract-from-intf intf-sexp)
      (for-each
       (lambda (item)
         (if (pair? item)
             (case (car item)
               ((type-def const-def)
                (set! decls (cons item decls)))
               (else #f))))
       (cddr intf-sexp)))  ;; skip tag + name
    (if (and (pair? sexp) (eq? (car sexp) 'cast3-file))
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((interface)
                  (extract-from-intf decl))
                 (else #f))))
         (cdr sexp)))
    (reverse decls)))

(define (mf-extract-module-funcs sexp)
  ;; Extract func-defs from modules AND interfaces.
  ;; Some modules (like SHA256Types) define procedures entirely
  ;; in the interface (no separate module body).
  (let ((funcs '()))
    (if (and (pair? sexp) (eq? (car sexp) 'cast3-file))
        (for-each
         (lambda (decl)
           (if (and (pair? decl)
                    (memq (car decl) '(module generic-module interface)))
               (for-each
                (lambda (item)
                  (if (and (pair? item) (eq? (car item) 'func-def))
                      (set! funcs (cons item funcs))))
                (cdr decl))))
         (cdr sexp)))
    (reverse funcs)))

(define (mf-extract-generics sexp)
  ;; Extract generic-interface, generic-module, interface-inst from a file.
  (let ((generics '()))
    (if (and (pair? sexp) (eq? (car sexp) 'cast3-file))
        (for-each
         (lambda (decl)
           (if (and (pair? decl)
                    (memq (car decl)
                          '(generic-interface generic-module interface-inst)))
               (set! generics (cons decl generics))))
         (cdr sexp)))
    (reverse generics)))

(define (mf-merge root-sexp)
  ;; Merge all parsed files into one (cast3-file ...).
  ;; Order:
  ;;   1. Type-defs and const-defs from all imported interfaces
  ;;   2. Generic-interface and generic-module from all files
  ;;   3. Interface-inst from all files
  ;;   4. Func-defs from all imported modules
  ;;   5. Root file's interface (with process type)
  ;;   6. Root file's module (with process body)
  (let ((all-decls '())       ;; type-defs, const-defs
        (all-generics '())    ;; generic-interface, generic-module, interface-inst
        (all-funcs '())       ;; func-defs from modules
        (root-iface #f)
        (root-module #f))

    ;; Process imported files (in reverse order so deps come first)
    (for-each
     (lambda (entry)
       (let ((sexp (cdr entry)))
         ;; Collect interface body declarations
         (set! all-decls (append all-decls (mf-extract-intf-body-decls sexp)))
         ;; Collect generics
         (set! all-generics (append all-generics (mf-extract-generics sexp)))
         ;; Collect func-defs from modules
         (set! all-funcs (append all-funcs (mf-extract-module-funcs sexp)))))
     (reverse *mf-parse-cache*))

    ;; Process root file
    ;; Collect interface body decls from root too (but not the interface itself)
    (set! all-decls (append all-decls (mf-extract-intf-body-decls root-sexp)))
    (set! all-generics (append all-generics (mf-extract-generics root-sexp)))

    ;; Find the root interface and module
    (if (and (pair? root-sexp) (eq? (car root-sexp) 'cast3-file))
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (case (car decl)
                 ((interface)
                  ;; Only keep the root's interface (with type-opaque/process-type)
                  (if (not root-iface) (set! root-iface decl)))
                 ((module)
                  (if (not root-module) (set! root-module decl)))
                 (else #f))))
         (cdr root-sexp)))

    ;; Build merged (cast3-file ...)
    (append (list 'cast3-file)
            all-decls
            all-generics
            all-funcs
            (if root-iface (list root-iface) '())
            (if root-module (list root-module) '()))))

;; --- Dequalification ---

(define (mf-dequalify sexp)
  ;; Recursively resolve qualified references to unqualified.
  ;; Known interface names are in *mf-intf-names*.
  (cond
   ((not (pair? sexp)) sexp)

   ;; (qualified-type "Intf" "Type") → (named-type "Type")
   ((eq? (car sexp) 'qualified-type)
    (if (member (cadr sexp) *mf-intf-names*)
        (list 'named-type (caddr sexp))
        sexp))

   ;; (field-access (ident "Intf") "member") → (ident "member")
   ;; when Intf is a known interface name
   ((and (eq? (car sexp) 'field-access)
         (pair? (cadr sexp))
         (eq? (car (cadr sexp)) 'ident)
         (member (cadr (cadr sexp)) *mf-intf-names*))
    (list 'ident (caddr sexp)))

   ;; New format: (member-access (id Intf) field) → (id field)
   ((and (eq? (car sexp) 'member-access)
         (pair? (cadr sexp))
         (eq? (car (cadr sexp)) 'id)
         (symbol? (cadr (cadr sexp)))
         (member (symbol->string (cadr (cadr sexp))) *mf-intf-names*))
    (list 'id (caddr sexp)))

   ;; (call-qualified "Intf" "proc" args...) → (call "proc" args...)
   ((eq? (car sexp) 'call-qualified)
    (cons 'call (cons (caddr sexp)
                      (map mf-dequalify (cdddr sexp)))))

   ;; (call (field-access (ident "Intf") "proc") args...)
   ;; → (call "proc" args...)
   ((and (eq? (car sexp) 'call)
         (pair? (cadr sexp))
         (eq? (car (cadr sexp)) 'field-access)
         (pair? (cadr (cadr sexp)))
         (eq? (car (cadr (cadr sexp))) 'ident)
         (member (cadr (cadr (cadr sexp))) *mf-intf-names*))
    (cons 'call (cons (caddr (cadr sexp))
                      (map mf-dequalify (cddr sexp)))))

   ;; New format: (apply (member-access (id Intf) proc) args...)
   ;; → (apply (id proc) args...)
   ((and (eq? (car sexp) 'apply)
         (pair? (cadr sexp))
         (eq? (car (cadr sexp)) 'member-access)
         (pair? (cadr (cadr sexp)))
         (eq? (car (cadr (cadr sexp))) 'id)
         (symbol? (cadr (cadr (cadr sexp))))
         (member (symbol->string (cadr (cadr (cadr sexp)))) *mf-intf-names*))
    (cons 'apply (cons (list 'id (caddr (cadr sexp)))
                       (map mf-dequalify (cddr sexp)))))

   ;; Recurse
   (else (map mf-dequalify sexp))))

;; --- Set-member expansion ---

(define (mf-expand-sets sexp)
  ;; Expand (set-member expr (ident "set-name")) to a chain of
  ;; equality comparisons using the set's member list.
  (cond
   ((not (pair? sexp)) sexp)

   ;; (set-member expr (ident "set-name")) or (set-member expr (id sym))
   ((and (eq? (car sexp) 'set-member)
         (pair? (caddr sexp))
         (memq (car (caddr sexp)) '(ident id)))
    (let* ((expr (mf-expand-sets (cadr sexp)))
           (raw-name (cadr (caddr sexp)))
           (set-name (if (symbol? raw-name) (symbol->string raw-name) raw-name))
           (members (assoc set-name *mf-set-table*)))
      (if (not members)
          ;; Not a known set — leave as-is
          (map mf-expand-sets sexp)
          ;; Expand to chain of equality comparisons
          (let ((member-list (cdr members)))
            (if (null? member-list)
                '(bool-lit #f)
                (let build ((ms member-list))
                  (if (null? (cdr ms))
                      ;; Last (or only) member
                      (list 'eq expr (list 'ident (car ms)))
                      ;; Multiple members: (|| (eq expr m1) rest)
                      (list '|| (list 'eq expr (list 'ident (car ms)))
                            (build (cdr ms))))))))))

   ;; Recurse
   (else (map mf-expand-sets sexp))))

;; --- Topology detection and flat-design construction ---

;; Check if a (cast3-file ...) has a root module with subcells.
(define (mf-has-subcells? sexp)
  (let loop ((decls (cdr sexp)))
    (cond
     ((null? decls) #f)
     ((and (pair? (car decls)) (eq? (car (car decls)) 'module))
      (let inner ((items (cdr (car decls))))
        (cond
         ((null? items) (loop (cdr decls)))
         ((and (pair? (car items)) (eq? (car (car items)) 'reveal))
          (let ((body (caddr (car items))))
            (if (and (pair? body)
                     (let check ((bs (cdr body)))
                       (cond ((null? bs) #f)
                             ((and (pair? (car bs)) (eq? (car (car bs)) 'subcells)) #t)
                             (else (check (cdr bs))))))
                #t
                (inner (cdr items)))))
         (else (inner (cdr items))))))
     (else (loop (cdr decls))))))

;; Convert a (cast3-file ...) with multiple modules into a
;; (flat-design ...) that cast3c-compile-design! expects.
;; Each module with a reveal/process → a process entry.
;; The root module (with subcells) → the top process.
(define (mf-to-flat-design sexp)
  (let ((processes '())
        (top-level-decls '()))
    (for-each
     (lambda (decl)
       (cond
        ((not (pair? decl)) #f)
        ((eq? (car decl) 'module)
         (let* ((mod-name (cadr decl))
                (mod-body (cdr decl)))
           ;; Find the reveal/process or reveal/subcells
           (for-each
            (lambda (item)
              (if (and (pair? item) (eq? (car item) 'reveal))
                  (let* ((type-name-raw (cadr item))
                         ;; Parser produces (ident "Name") or (id sym), extract string
                         (type-name (cond
                                     ((and (pair? type-name-raw)
                                           (eq? (car type-name-raw) 'ident))
                                      (cadr type-name-raw))
                                     ((and (pair? type-name-raw)
                                           (eq? (car type-name-raw) 'id))
                                      (let ((n (cadr type-name-raw)))
                                        (if (symbol? n) (symbol->string n) n)))
                                     (else type-name-raw)))
                         (body (caddr item)))
                    (if (pair? body)
                        (let ((ports-clause
                               (let find-ports ((bs (cdr body)))
                                 (cond ((null? bs) '(ports))
                                       ((and (pair? (car bs))
                                             (eq? (car (car bs)) 'process-type))
                                        (car bs))
                                       (else (find-ports (cdr bs))))))
                              (blocks (filter (lambda (b)
                                               (and (pair? b)
                                                    (memq (car b) '(chp subcells))))
                                             (cdr body))))
                          (set! processes
                                (cons (append (list 'process mod-name type-name
                                                    (cons 'ports
                                                          (if (eq? (car ports-clause) 'ports)
                                                              (cdr ports-clause)
                                                              (cdr ports-clause))))
                                              blocks)
                                      processes)))))))
            mod-body)))
        ;; Collect non-module top-level decls (interfaces, type-defs, etc.)
        (else (set! top-level-decls (cons decl top-level-decls)))))
     (cdr sexp))
    ;; Build the flat-design
    (append (list 'flat-design)
            (reverse top-level-decls)
            (reverse processes))))

;; --- Post-generics processing ---

(define (mf-hoist-and-wrap expanded-sexp)
  ;; After generics expansion, the sexp may contain multiple modules.
  ;; Hoist func-defs from non-process modules to top level, then
  ;; build a wrapper for the root process module.
  ;;
  ;; Returns a (cast3-file ...) suitable for cast3c-compile-sexp!.
  (let* ((decls (cdr expanded-sexp))
         ;; Find the root module (the one with a process/reveal)
         (root-mod #f)
         (hoisted-funcs '())
         (other-decls '()))

    ;; Classify declarations
    (for-each
     (lambda (decl)
       (cond
        ((not (pair? decl))
         (set! other-decls (cons decl other-decls)))
        ((eq? (car decl) 'module)
         ;; Check if this module has a reveal with a process
         (let ((has-process
                (let loop ((items (cdr decl)))
                  (cond
                   ((null? items) #f)
                   ((and (pair? (car items))
                         (eq? (car (car items)) 'reveal)
                         (pair? (cddr (car items)))
                         (pair? (caddr (car items)))
                         (eq? (car (caddr (car items))) 'process))
                    #t)
                   (else (loop (cdr items)))))))
           (if has-process
               (set! root-mod decl)
               ;; Non-process module: hoist its func-defs
               (for-each
                (lambda (item)
                  (if (and (pair? item) (eq? (car item) 'func-def))
                      (set! hoisted-funcs (cons item hoisted-funcs))))
                (cdr decl)))))
        (else
         (set! other-decls (cons decl other-decls)))))
     decls)

    (if (not root-mod)
        (error "cast3c-multifile: no process module found"))

    ;; Build the final (cast3-file ...)
    ;; Put all interfaces first (for const registration), then
    ;; hoisted funcs, then the root module.
    (append (list 'cast3-file)
            (reverse other-decls)
            (reverse hoisted-funcs)
            (list root-mod))))

;; --- Split chained unpack.field patterns ---
;;
;; The factored MIPS uses:  op := unpack(instr, rtype_fields).op
;; Which parses as: (assign op (field-access (unpack instr type) "op"))
;; Cast3c can't handle chained unpack.field — it needs a temp:
;;   __upk_N := unpack(instr, type);  op := __upk_N.op

(define *mf-unpack-counter* 0)

(define (mf-split-chained-unpacks sexp)
  (cond
   ((not (pair? sexp)) sexp)
   ;; (assign LHS (field-access (unpack SRC TYPE) FIELD))
   ;; → (seq (var-decl tmp TYPE) (assign tmp (unpack SRC TYPE))
   ;;        (assign LHS (field-access tmp FIELD)))
   ;; Also handles new format: (member-access (unpack SRC TYPE) field-sym)
   ((and (eq? (car sexp) 'assign)
         (pair? (caddr sexp))
         (memq (car (caddr sexp)) '(field-access member-access))
         (pair? (cadr (caddr sexp)))
         (eq? (car (cadr (caddr sexp))) 'unpack))
    (let* ((lhs (cadr sexp))
           (fa (caddr sexp))
           (fa-tag (car fa))
           (unpack-expr (cadr fa))
           (field-name (caddr fa))
           (src (cadr unpack-expr))
           (type (caddr unpack-expr))
           (tmp (begin (set! *mf-unpack-counter* (+ *mf-unpack-counter* 1))
                       (string-append "__upk_" (number->string *mf-unpack-counter*)))))
      (list 'seq
            (list 'var-decl tmp type)
            (list 'assign (list 'ident tmp) (list 'unpack src type))
            (list 'assign lhs (list fa-tag (list 'ident tmp) field-name)))))
   ;; Also handle bare (field-access (unpack ...) field) in expression context
   ;; by recursing into sub-expressions
   (else (map mf-split-chained-unpacks sexp))))

;; --- Resolve named types ---

(define *mf-type-defs* '())  ;; alist: name → type-sexp

(define (mf-build-type-table! sexp)
  ;; Build type-def table from the merged sexp.
  (set! *mf-type-defs* '())
  (if (and (pair? sexp) (eq? (car sexp) 'cast3-file))
      (for-each
       (lambda (decl)
         (if (and (pair? decl) (eq? (car decl) 'type-def))
             (set! *mf-type-defs*
                   (cons (cons (cadr decl) (caddr decl))
                         *mf-type-defs*))))
       (cdr sexp))))

(define (mf-resolve-named-type ty)
  ;; If ty is (named-type "X") or (id sym) and X is defined as an array-type,
  ;; replace with the resolved array type. Also resolves const refs
  ;; in array bounds. Handles transitive named types.
  (cond
   ((not (pair? ty)) ty)
   ((memq (car ty) '(named-type id))
    (let* ((raw (cadr ty))
           (name (if (symbol? raw) (symbol->string raw) raw))
           (entry (assoc name *mf-type-defs*)))
      (if entry
          (let ((underlying (cdr entry)))
            (cond
             ;; Array type → resolve and expand
             ((and (pair? underlying) (eq? (car underlying) 'array-type))
              (mf-resolve-array-type underlying))
             ;; Another named type → follow the chain
             ((and (pair? underlying) (memq (car underlying) '(named-type id)))
              (mf-resolve-named-type underlying))
             ;; Otherwise keep the named-type
             (else ty)))
          ty)))
   (else ty)))

(define (mf-resolve-array-type arr-ty)
  ;; Resolve const refs in array bounds and element type.
  ;; Handles both (array-type (subrange-type lo hi) elem) and
  ;; (array-type lo hi elem) formats.
  (let* ((bounds (array-type-bounds arr-ty))
         (lo (mf-resolve-const-in-expr (car bounds)))
         (hi (mf-resolve-const-in-expr (cadr bounds)))
         (elem (mf-resolve-named-type (caddr bounds))))
    (list 'array-type lo hi elem)))

(define (mf-resolve-const-in-expr expr)
  ;; Resolve (ident "X") or (id sym) to (int-lit N) / bare number
  ;; using const table, and fold arithmetic.
  (cond
   ((number? expr) expr)
   ((not (pair? expr)) expr)
   ((eq? (car expr) 'int-lit) expr)
   ((eq? (car expr) 'ident)
    (let ((entry (assoc (cadr expr) *mf-const-table*)))
      (if entry (cdr entry) expr)))
   ((eq? (car expr) 'id)
    (let* ((name (if (symbol? (cadr expr)) (symbol->string (cadr expr)) (cadr expr)))
           (entry (assoc name *mf-const-table*)))
      (if entry (cdr entry) expr)))
   ((memq (car expr) '(sub add mul div - + * /))
    (let* ((a (mf-resolve-const-in-expr (cadr expr)))
           (b (mf-resolve-const-in-expr (caddr expr)))
           (av (cond ((number? a) a)
                     ((and (pair? a) (eq? (car a) 'int-lit)) (cadr a))
                     (else #f)))
           (bv (cond ((number? b) b)
                     ((and (pair? b) (eq? (car b) 'int-lit)) (cadr b))
                     (else #f))))
      (if (and av bv)
          (case (car expr)
            ((sub -) (- av bv))
            ((add +) (+ av bv))
            ((mul *) (* av bv))
            ((div /) (quotient av bv)))
          (list (car expr) a b))))
   (else (map mf-resolve-const-in-expr expr))))

(define (mf-resolve-types-in-sexp sexp)
  ;; Walk sexp, resolving named types that are arrays everywhere.
  ;; This handles var-decl in process bodies AND inside func-def bodies.
  (cond
   ((not (pair? sexp)) sexp)
   ((eq? (car sexp) 'var-decl)
    (list 'var-decl (cadr sexp) (mf-resolve-named-type (caddr sexp))))
   ((eq? (car sexp) 'var-decl-init)
    (list 'var-decl-init (cadr sexp)
          (mf-resolve-named-type (caddr sexp))
          (mf-resolve-types-in-sexp (cadddr sexp))))
   ;; Formal parameter types in func-defs
   ((eq? (car sexp) 'formal)
    ;; (formal "name" direction type) or (formal "name" type)
    (if (>= (length sexp) 4)
        (list 'formal (cadr sexp) (caddr sexp)
              (mf-resolve-named-type (cadddr sexp)))
        (if (= (length sexp) 3)
            (list 'formal (cadr sexp)
                  (mf-resolve-named-type (caddr sexp)))
            sexp)))
   ;; Port declarations
   ((eq? (car sexp) 'port)
    (list 'port (cadr sexp) (caddr sexp)
          (mf-resolve-named-type (cadddr sexp))))
   ;; Unpack: (unpack expr (named-type "X")) → resolve the type
   ((eq? (car sexp) 'unpack)
    (list 'unpack (mf-resolve-types-in-sexp (cadr sexp))
          (mf-resolve-named-type (caddr sexp))))
   ;; type-def: resolve const expressions in the RHS
   ((eq? (car sexp) 'type-def)
    (list 'type-def (cadr sexp)
          (mf-resolve-type-body (caddr sexp))))
   ;; bits-type with const expression: resolve to literal
   ((eq? (car sexp) 'bits-type)
    (list 'bits-type (mf-resolve-const-in-expr (cadr sexp))))
   ;; nat-type with const bounds
   ((memq (car sexp) '(nat-type nat-sugar-type int-type))
    (cons (car sexp)
          (map mf-resolve-const-in-expr (cdr sexp))))
   ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL) — resolve WIDTH
   ((eq? (car sexp) 'integer)
    (list 'integer (cadr sexp) (caddr sexp)
          (mf-resolve-const-in-expr (cadddr sexp))
          (car (cddddr sexp))))
   (else (map mf-resolve-types-in-sexp sexp))))

;; Resolve const expressions and named types in a type definition body.
(define (mf-resolve-type-body ty)
  (cond
   ((not (pair? ty)) ty)
   ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL) — resolve WIDTH
   ((eq? (car ty) 'integer)
    (list 'integer (cadr ty) (caddr ty)
          (mf-resolve-const-in-expr (cadddr ty))
          (car (cddddr ty))))
   ((eq? (car ty) 'bits-type)
    (list 'bits-type (mf-resolve-const-in-expr (cadr ty))))
   ((memq (car ty) '(nat-type nat-sugar-type int-type))
    (cons (car ty) (map mf-resolve-const-in-expr (cdr ty))))
   ((eq? (car ty) 'array-type)
    (mf-resolve-array-type ty))
   ((memq (car ty) '(named-type id))
    (mf-resolve-named-type ty))
   ((eq? (car ty) 'record-type)
    (cons 'record-type
          (map (lambda (f)
                 (if (and (pair? f) (eq? (car f) 'field))
                     (list 'field (cadr f) (mf-resolve-type-body (caddr f)))
                     f))
               (cdr ty))))
   (else ty)))

;; --- Resolve interface-inst actuals ---

(define (mf-resolve-inst-actuals sexp)
  ;; Walk sexp; for each (interface-inst name generic (actuals ...)),
  ;; resolve (ident "X") actuals to (int-lit N) using *mf-const-table*.
  (cond
   ((not (pair? sexp)) sexp)
   ((eq? (car sexp) 'interface-inst)
    ;; (interface-inst "Name" "Generic" (actuals arg1 arg2 ...))
    ;; or  (interface-inst "Name" "Generic") — no actuals
    (if (< (length sexp) 4)
        sexp  ;; no actuals to resolve
        (let* ((inst-name (cadr sexp))
               (gen-name  (caddr sexp))
               (actuals   (cadddr sexp))
               (resolved-actuals
                (cons 'actuals
                      (map (lambda (a)
                             (mf-resolve-const-ref a))
                           (cdr actuals)))))
          (list 'interface-inst inst-name gen-name resolved-actuals))))
   (else (map mf-resolve-inst-actuals sexp))))

(define (mf-resolve-const-ref expr)
  ;; Resolve an expression that might be (ident "constname") or (id sym) to its value.
  (cond
   ((number? expr) expr)
   ((not (pair? expr)) expr)
   ((eq? (car expr) 'ident)
    (let ((entry (assoc (cadr expr) *mf-const-table*)))
      (if entry (cdr entry) expr)))
   ((eq? (car expr) 'id)
    (let* ((name (if (symbol? (cadr expr)) (symbol->string (cadr expr)) (cadr expr)))
           (entry (assoc name *mf-const-table*)))
      (if entry (cdr entry) expr)))
   ;; Recurse for compound expressions
   (else (map mf-resolve-const-ref expr))))

;; --- Main entry ---

;; Additional search paths for multi-file compilation.
;; Set this before calling cast3c-compile-multifile! to add
;; directories where imported modules can be found.
(define *mf-extra-search-path* '())

(define (cast3c-compile-multifile! root-cast3-path)
  (display (string-append "cast3c-multifile: compiling " root-cast3-path))
  (newline)

  ;; Step 1: Get cast3fe path
  (let* ((m3u *m3utils*)
         (raw (run-command (string-append m3u "/m3arch.sh")))
         (tgt (substring raw 0 (- (string-length raw) 1)))
         (fe  (string-append m3u "/cast3/parse/" tgt "/cast3fe")))
    (set! *mf-fe-path* fe)

    ;; Step 2: Compute search path.
    ;; Includes root dir, current dir, and any extra paths set by user.
    (let* ((root-dir (mf-path-directory root-cast3-path))
           (search-path (append (list root-dir ".")
                                *mf-extra-search-path*)))

      ;; Step 3: Parse root file
      (let ((root-sexp (mf-parse root-cast3-path)))

        ;; Step 4: Demand-load all imports
        (set! *mf-parse-cache* '())
        (mf-load-imports! root-sexp search-path '())

        ;; Step 5: Build const/set/interface tables
        (mf-build-tables! (cons (cons "__root__" root-sexp)
                                *mf-parse-cache*))

        ;; Step 6: Merge all files
        (let ((merged (mf-merge root-sexp)))
          (display (string-append "cast3c-multifile: merged "
                                  (number->string (+ 1 (length *mf-parse-cache*)))
                                  " file(s)"))
          (newline)

          ;; Step 7: Dequalify
          (let ((dequalified (mf-dequalify merged)))

            ;; Step 7.3: Split chained unpack.field patterns
            (let ((dequalified (mf-split-chained-unpacks dequalified)))

            ;; Step 7.5: Build type table and resolve named array types
            (mf-build-type-table! dequalified)
            (let ((dequalified (mf-resolve-types-in-sexp dequalified)))

            ;; Step 8: Expand set-member
            (let ((sets-expanded (mf-expand-sets dequalified)))

              ;; Step 8.5: Resolve const refs in interface-inst actuals
              ;; e.g. (ident "wordsize") → (int-lit 32)
              (let ((sets-expanded (mf-resolve-inst-actuals sets-expanded)))

              ;; Step 9: Expand generics (if any)
              (let ((gen-expanded
                     (if (cast3c-sexp-has-generics? sets-expanded)
                         (begin
                           (display "cast3c-multifile: expanding generics...")
                           (newline)
                           (cast3c-expand-generics sets-expanded))
                         sets-expanded)))

                ;; Step 10: Post-process — hoist func-defs, build wrapper
                (let ((final (mf-hoist-and-wrap gen-expanded)))
                  (display "cast3c-multifile: compiling flattened design...")
                  (newline)

                  ;; Step 11: Compile — detect single-process vs topology.
                  ;; If the root module has subcells, this is a multi-process
                  ;; design: build a flat-design from the MERGED sexp (before
                  ;; hoist-and-wrap, which discards non-root modules).
                  (let ((is-topology (mf-has-subcells? final)))
                    (if is-topology
                        (begin
                          (display "cast3c-multifile: topology detected — using design compiler")
                          (newline)
                          (let ((flat (mf-to-flat-design gen-expanded)))
                            (cast3c-compile-design! flat)))
                        (cast3c-compile-sexp! final)))))))))))))))


;; ===================================================================
;; cast3c -c entry point: compile a single .cast3 file
;; ===================================================================
;;
;; (cast3c-compile-one! "file.cast3" '("dir1" "dir2") "out-dir")
;;
;; Parses the input file, elaborates (with multi-file import
;; resolution via the search path), and compiles the resulting
;; process(es) to M3 in out-dir.

(define (cast3c-compile-one! root-file search-path out-dir)
  ;; 0. Load elaborator on first use
  (ensure-elaborator-loaded!)

  ;; 1. Set output directory
  (set! *build-dir* (string-append out-dir "/"))
  (system (string-append "mkdir -p " *build-dir*))

  ;; 2. Find parser binary: same directory as cast3c binary
  (let* ((m3u (Env.Get "M3UTILS"))
         (cast3-root (if m3u (string-append m3u "/cast3") "."))
         (parser (string-append cast3-root "/parse/ARM64_DARWIN/cast3fe")))

    ;; 3. Set up elaborator
    (elab-set-parser! parser)
    (elab-set-search-path!
      (append (list (file-directory root-file))
              search-path
              (list ".")))
    (elab-reset-caches!)

    ;; 4. Parse the input file
    (display (string-append "cast3c -c: parsing " root-file)) (newline)
    (let ((parsed (parse-cast3-file root-file)))
      (if (not parsed)
          (error (string-append "cast3c -c: parse failed for " root-file)))

      ;; 5. Elaborate
      (display "cast3c -c: elaborating...") (newline)
      (let* ((flat (elaborate parsed))
             ;; 5b. Collect type-defs and func-defs from all imported files
             ;; AND from the current file.  The elaborator resolves types
             ;; inline but doesn't include type-def declarations in the
             ;; flat-design output.  The compiler needs them to register
             ;; record/enum layouts.
             (imported-defs (collect-imported-defs))
             (local-type-defs (cast3c-extract-type-defs parsed))
             (flat (append (list (car flat))    ;; 'flat-design tag
                           imported-defs        ;; type-defs, const-defs from imports
                           local-type-defs      ;; type-defs from current file
                           (cdr flat))))        ;; original flat-design contents

        ;; 6. Compile
        (display "cast3c -c: compiling...") (newline)
        ;; DEBUG: dump last 5 items
        (let ((items (cdr flat)))
          (let loop ((i (- (length items) 5)) (rest items))
            (if (> i 0) (loop (- i 1) (cdr rest))
                (for-each (lambda (item)
                  (if (pair? item)
                      (begin (display "  ITEM-TAG: ") (display (car item))
                             (display " sym?=") (display (symbol? (car item)))
                             (if (> (length item) 1) (begin (display " ") (display (cadr item))))
                             (newline))))
                  rest))))
        (cast3c-compile-design! flat)

        (display (string-append "cast3c -c: output in " *build-dir*))
        (newline)))))

;; Collect type-defs, const-defs, and func-defs from all cached
;; imported files.  The elaborator caches parsed files in
;; *elab-parsed-files* during import resolution.  We scan those
;; cached S-expressions to extract declarations the compiler needs.
(define (collect-imported-defs)
  (define defs '())
  (define seen '())
  (define (add-if-new item)
    (let ((name (cadr item)))
      (if (not (member name seen))
          (begin
            (set! seen (cons name seen))
            (set! defs (cons item defs))))))
  (define (scan-body body)
    (for-each
     (lambda (item)
       (if (and (pair? item)
                (memq (car item) '(type-def const-def func-def process)))
           (add-if-new item)))
     body))
  (define (scan-decl decl)
    (if (pair? decl)
        (cond
          ((memq (car decl) '(interface generic-interface
                               module generic-module))
           (scan-body (cddr decl)))
          ;; Also collect process definitions from module reveals
          ((eq? (car decl) 'process)
           (add-if-new decl))
          (else #f))))
  (define (scan-file name sexp)
    (if (and (pair? sexp) (eq? (car sexp) 'cast3-file))
        (for-each scan-decl (cdr sexp))))
  (for-each
   (lambda (name)
     (scan-file name (*elab-parsed-files* 'retrieve name)))
   (*elab-parsed-files* 'keys))
  (reverse defs))

;; Extract directory from a file path (everything before last /)
(define (file-directory path)
  (let ((idx (let loop ((i (- (string-length path) 1)))
               (cond ((< i 0) -1)
                     ((char=? (string-ref path i) #\/) i)
                     (else (loop (- i 1)))))))
    (if (>= idx 0)
        (substring path 0 idx)
        ".")))

;; ===================================================================
;; Patch .imports for array element types
;; ===================================================================
;;
;; do-m3! may miss UIntN types used by array element declarations.
;; This scans the .m3 file for "UIntN." patterns (indicating use of
;; a UIntN type module) and adds missing entries to the .imports file.

;; ===================================================================
;; Helpers for injecting procedure declarations into .m3 files
;; ===================================================================

(define (cast3c-read-file path)
  ;; Read entire file as a string.
  (let ((port (open-input-file path)))
    (let loop ((chars '()))
      (let ((c (read-char port)))
        (if (eof-object? c)
            (begin (close-input-port port)
                   (list->string (reverse chars)))
            (loop (cons c chars)))))))

(define (cast3c-find-first-procedure text)
  ;; Find the insertion point for compiled procedures.
  ;; Insert before PROCEDURE Build (after Run, Closure, types).
  (let ((build-pos (string-search-from text "PROCEDURE Build" 0)))
    (if build-pos
        build-pos
        ;; Fallback: find first PROCEDURE after the type declarations
        ;; by looking for a newline followed by PROCEDURE
        (let ((run-pos (string-search-from text "PROCEDURE Run" 0)))
          (if run-pos
              ;; Find the end of PROCEDURE Run (next blank line)
              (let ((end-run (string-search-from text "END Run;" run-pos)))
                (if end-run
                    (+ end-run (string-length "END Run;") 1)
                    #f))
              #f)))))

(define (cast3c-find-begin-end text)
  ;; Find "BEGIN END" near the end of the module.
  (let ((target "BEGIN END"))
    (let scan ((i (- (string-length text) (string-length target) 20)))
      (if (< i 0) #f
          (if (and (<= (+ i (string-length target)) (string-length text))
                   (string=? (substring text i (+ i (string-length target))) target))
              i
              (scan (- i 1)))))))

(define (cast3c-count-procedures text)
  ;; Count occurrences of "PROCEDURE " in the text.
  (let ((target "PROCEDURE "))
    (let scan ((i 0) (count 0))
      (if (> (+ i (string-length target)) (string-length text)) count
          (if (string=? (substring text i (+ i (string-length target))) target)
              (scan (+ i (string-length target)) (+ count 1))
              (scan (+ i 1) count))))))

;; cast3c-patch-imports! DELETED (#45).
;; Import tracking is now handled properly:
;; - Procedure formal types via *procedure-signature-imports*
;; - Proposed types via CHP-3 var-intfs in do-m3!
;; Both are merged into the .imports file by do-m3! before writing.

;; Widen var1 type declarations in the process body based on procedure
;; formal types.  The pipeline can't see through proc-call boundaries,
;; so variables passed as VAR/+- parameters may have narrower types
;; in the process body than the procedure expects.
;;
;; Builds a mapping: variable-name → widest-type from all procedure
;; formals that reference it.  Then walks the text tree and updates
;; var1 declarations to use the widest type.
;; Truncate non-integer numbers in the text tree to integers.
;; fold-constants may produce 0.5 from integer division (Scheme's /
;; returns floats for non-exact division).  interval.scm can't handle
;; non-integer values.  All CHP-3 arithmetic is integer, so truncation
;; is semantically correct.
(define (cast3c-truncate-floats tree)
  (cond
   ((not (pair? tree))
    (if (and (number? tree) (not (integer? tree)))
        (inexact->exact (truncate tree))
        tree))
   (else
    (cons (cast3c-truncate-floats (car tree))
          (cast3c-truncate-floats (cdr tree))))))

;; Remove initialization assignments for proc-call VAR arg variables.
;; These are `x := 0` assignments from the CHP source init section
;; (e.g., `syscall_pending := false`).  If left in, fold-constants
;; propagates 0 into selection guards, making them always false.
;; Frame fields are zero-initialized by M3, so the init is redundant.
;; Build a set of boolean/enum variable names from var1 declarations.
;; These are variables whose init := 0 can be safely removed
;; (they're selection guards, not program logic like pc := 0).
(define *cast3c-guard-vars* '())

(define (cast3c-collect-guard-vars tree)
  ;; Find var1 declarations with width ≤ 4 (bool=1, enum≤4)
  ;; and that are in *the-initvars*.
  (cond
   ((not (pair? tree)) #f)
   ((and (eq? (car tree) 'var1)
         (pair? (cadr tree))
         (eq? (car (cadr tree)) 'decl1))
    (let* ((decl (cadr tree))
           (id (cadr (cadr decl)))  ;; id from (id sym)
           (ty (caddr decl)))
      (if (and (member id *the-initvars*)
               (pair? ty)
               (or (and (integer-type? ty)
                        (number? (cadddr ty))
                        (<= (cadddr ty) 4))
                   (eq? (car ty) 'boolean)))
          (set! *cast3c-guard-vars*
                (cons id *cast3c-guard-vars*)))))
   (else (for-each cast3c-collect-guard-vars (cdr tree)))))

(define (cast3c-remove-initvar-assigns tree)
  ;; Remove x := 0 assignments for boolean/enum guard variables.
  ;; Do NOT remove integer inits (pc := 0, hi := 0, etc.)
  (cond
   ((not (pair? tree)) tree)
   ((and (eq? (car tree) 'assign)
         (pair? (cadr tree))
         (eq? (car (cadr tree)) 'id)
         (member (cadr (cadr tree)) *cast3c-guard-vars*)
         (or (equal? (caddr tree) 0)
             (eq? (caddr tree) #f)))
    'skip)
   (else
    (cons (cast3c-remove-initvar-assigns (car tree))
          (cast3c-remove-initvar-assigns (cdr tree))))))

;; Add (else skip) to local-ifs that lack an else arm.
;; CHP-3 selections are deterministic: if no guard is true, skip.
;; Fix false outer implement-local-if guards in procedure text.
;; The pipeline assigns (integer 0 0 () ()) — a TYPE expression —
;; to guard variables, making them always false.  Replace these
;; assignments with value 1 (always true) so the procedure body
;; executes.
;; cast3c-fix-outer-guard: DELETED (issue #13).
;; With booleans as booleans, guard variables have (boolean #f) type.
;; The pipeline no longer confuses TYPE expressions with values.

;; Save proc-call argument lists from the text tree BEFORE the
;; Insert temporaries for proc-call VALUE args and return values.
;; For each VALUE arg, create a temp with the formal's declared type.
;; For return values where the declared return type is unbounded,
;; create a return temp.  The pipeline compiles the assignments and
;; handles type conversion (mask, native→dynamic, etc.).
(define *cast3c-pct-counter* 0)

(define (cast3c-insert-proc-call-temps tree)
  (define (lookup-func name)
    (if (not *the-func-tbl*) #f
        (let* ((sym (if (string? name) (string->symbol name) name))
               (entry (*the-func-tbl* 'retrieve sym)))
          (if (and (pair? entry)
                   (not (eq? entry '*hash-table-search-failed*))
                   (eq? (car entry) 'function)
                   (>= (length entry) 4))
              entry #f))))

  (define (get-formals name)
    (let ((sk (lookup-func name)))
      (if sk
          (let ((fn (caddr sk)))
            (if (and (pair? fn) (eq? (car fn) 'formals))
                (cdr fn) '()))
          '())))

  (define (get-return-type name)
    (let ((sk (lookup-func name)))
      (if sk
          (let ((rt (cadddr sk)))
            (if (and (pair? rt) (not (eq? (car rt) 'void-type)))
                (cast3c-convert-type rt) #f))
          #f)))

  (define (formal-is-value? f)
    (let ((rest (cddr f)))
      (or (null? rest)
          (not (memq (car rest) '(+ +-))))))

  (define (formal-declared-type f)
    (if (< (length f) 3) #f
        (let ((rest (cddr f)))
          (cond ((null? rest) #f)
                ((memq (car rest) '(- + +-))
                 (if (pair? (cdr rest))
                     (let ((ty (cadr rest)))
                       (if (pair? ty) (cast3c-convert-type ty) #f))
                     #f))
                (else
                 (let ((ty (car rest)))
                   (if (pair? ty) (cast3c-convert-type ty) #f)))))))

  (define (make-tmp)
    (let ((tmp (string->symbol
                (string-append "_pct"
                  (number->string *cast3c-pct-counter*)))))
      (set! *cast3c-pct-counter* (+ *cast3c-pct-counter* 1))
      tmp))

  (define (transform-pc pc-node)
    ;; Returns (new-proc-call . pre-stmts)
    (let* ((name (cadr pc-node))
           (args (cddr pc-node))
           (formals (get-formals name)))
      (if (null? formals)
          (cons pc-node '())
          (let loop ((as args) (fs formals) (new-args '()) (pre '()))
            (if (null? as)
                (cons (cons 'proc-call (cons name (reverse new-args)))
                      (reverse pre))
                (let* ((a (car as))
                       (f (if (pair? fs) (car fs) #f))
                       (is-val (and f (formal-is-value? f)))
                       (ftype (and is-val f (formal-declared-type f))))
                  (if (and ftype (pair? ftype)
                           (or (integer-type? ftype) (boolean-type? ftype)))
                      (let ((tmp (make-tmp)))
                        (loop (cdr as)
                              (if (pair? fs) (cdr fs) '())
                              (cons (list 'id tmp) new-args)
                              (append pre
                                (list (list 'var1 (list 'decl1
                                        (list 'id tmp) ftype 'none))
                                      (list 'assign (list 'id tmp) a)))))
                      (loop (cdr as)
                            (if (pair? fs) (cdr fs) '())
                            (cons a new-args) pre))))))))

  (define (walk node)
    (cond
     ((not (pair? node)) node)
     ;; (assign lhs (proc-call ...))
     ((and (eq? (car node) 'assign)
           (pair? (caddr node))
           (eq? (car (caddr node)) 'proc-call))
      (let* ((result (transform-pc (caddr node)))
             (new-pc (car result))
             (pre (cdr result))
             (pc-name (cadr (caddr node)))
             (ret-type (get-return-type pc-name))
             (need-ret (and ret-type (pair? ret-type)
                            (integer-type? ret-type)
                            (not (number? (cadddr ret-type))))))
        (if (and (null? pre) (not need-ret))
            node
            (if need-ret
                (let ((rtmp (make-tmp)))
                  (cons 'sequence
                        (append pre
                          (list (list 'var1 (list 'decl1
                                  (list 'id rtmp) ret-type 'none))
                                (list 'assign (list 'id rtmp) new-pc)
                                (list 'assign (cadr node) (list 'id rtmp))))))
                (cons 'sequence
                      (append pre
                        (list (list 'assign (cadr node) new-pc))))))))
     ;; (eval (proc-call ...))
     ((and (eq? (car node) 'eval)
           (pair? (cadr node))
           (eq? (car (cadr node)) 'proc-call))
      (let* ((result (transform-pc (cadr node)))
             (new-pc (car result))
             (pre (cdr result)))
        (if (null? pre)
            node
            (cons 'sequence
                  (append pre (list (list 'eval new-pc)))))))
     ;; Recurse
     (else (map walk node))))

  (walk tree))

;; Save proc-call argument lists from the text tree BEFORE the
;; pipeline runs.  Returns an alist: ((name . (arg1 arg2 ...)) ...)
;; for each unique proc-call name.
(define (cast3c-save-proc-call-args tree)
  (cond
   ((not (pair? tree)) '())
   ((eq? (car tree) 'apply)
    ;; (apply (id name) arg1 arg2 ...)
    (let ((name-node (cadr tree)))
      (if (and (pair? name-node) (eq? (car name-node) 'id))
          (list (cons (cadr name-node) (cddr tree)))
          '())))
   (else
    (apply append (map cast3c-save-proc-call-args (cdr tree))))))

;; Restore original proc-call arguments in the compiled text.
;; Only restores arguments that were REPLACED with literals by the
;; pipeline — keeps pipeline-modified arguments that are still
;; variable references (they may have been correctly transformed).
(define (cast3c-restore-proc-call-args tree saved)
  (cond
   ((not (pair? tree)) tree)
   ((eq? (car tree) 'proc-call)
    (let* ((name (cadr tree))
           (name-sym (if (string? name) (string->symbol name) name))
           (saved-entry (assq name-sym saved))
           (current-args (cddr tree)))
      (if (and saved-entry
               (= (length (cdr saved-entry)) (length current-args)))
          ;; Merge: for each arg, if pipeline produced a literal
          ;; but the original was a variable ref, restore the original.
          (cons 'proc-call
                (cons name
                      (map (lambda (orig cur)
                             (if (and (or (number? cur) (bigint? cur))
                                      (pair? orig)
                                      (eq? (car orig) 'id))
                                 orig  ;; restore variable reference
                                 cur))  ;; keep pipeline result
                           (cdr saved-entry) current-args)))
          tree)))
   (else
    (cons (car tree)
          (map (lambda (sub) (cast3c-restore-proc-call-args sub saved))
               (cdr tree))))))

;; Extract variable names used as function/procedure call arguments.
;; Scans for (apply (id name) args...) and (proc-call name args...) nodes.
;; Returns a list of symbols (variable ids) that appear as arguments,
;; excluding literals.  These must be protected from
;; patch-uninitialized-uses (which would replace them with 0).
(define (cast3c-extract-proc-call-vars tree)
  (cond
   ((not (pair? tree)) '())
   ((or (eq? (car tree) 'proc-call)
        (eq? (car tree) 'apply))
    ;; Extract ident arguments from args
    (let ((args (if (eq? (car tree) 'apply)
                    (cddr tree)   ;; (apply (id name) arg1 arg2 ...)
                    (cddr tree)))) ;; (proc-call name arg1 arg2 ...)
      (apply append
             (map (lambda (a)
                    (cond ((and (pair? a) (eq? (car a) 'id))
                           (list (cadr a)))
                          ((and (pair? a) (eq? (car a) 'array-access)
                                (pair? (cadr a)) (eq? (car (cadr a)) 'id))
                           (list (cadr (cadr a))))
                          (else (cast3c-extract-proc-call-vars a))))
                  args))))
   (else
    (apply append (map cast3c-extract-proc-call-vars (cdr tree))))))

;; Patch .i3 file imports for UIntN types referenced by procedure signatures.
;; Scans the .i3 file for UIntN references and injects missing IMPORT lines.

;; Override m3-frame-variables to include proc-call VAR argument
;; variables as Frame fields in CHP-3 mode.  This ensures M3
;; zero-initializes them (block-local copies have garbage) and
;; their types match procedure formals for VAR parameter passing.
(let ((original-m3-frame-variables m3-frame-variables))
  (set! m3-frame-variables
        (lambda (the-blocks the-decls cell-info)
          (let ((base (original-m3-frame-variables
                        the-blocks the-decls cell-info)))
            (if (and (chp3-mode?)
                     (not *compiling-procedure*)
                     (pair? *the-initvars*))
                (set-union base *the-initvars*)
                base)))))

;; Override m3-write-shared-locals.
;; The compiled version captures a stale m3-convert-vardecl that
;; doesn't handle struct types correctly.  Re-define it here
;; so it uses the current (runtime) m3-convert-vardecl and m3-type.
(set! m3-write-shared-locals
  (lambda (w the-blocks cell-info the-decls)
    (let* ((shared-local-ids (m3-frame-variables the-blocks the-decls cell-info))
           (v1s              (map (curry find-decl the-decls) shared-local-ids)))
      (w "    (* shared locals list *)" dnl)
      (map (lambda (dt) (w "    " dt dnl))
           (map m3-convert-vardecl (filter identity v1s)))
      (w dnl
         "    (* dynamic scratchpad *)" dnl)
      (w "    " (pad 40 "a, b, c") " : DynamicInt.T;" dnl))))

(display "cast3c-driver.scm loaded.") (newline)
