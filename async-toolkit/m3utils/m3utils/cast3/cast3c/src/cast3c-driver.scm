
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
;;   - cast3c-extract-process     Extract process info from S-expression
;;   - cast3c-compile-sexp!       Main compilation flow (steps 0-9)
;;   - cast3c-compile-file!       Compile from pre-parsed S-expression file
;;   - cast3c-compile-cast3!      Compile from .cast3 source (via cast3fe)
;;   - cast3c-compile!            Compile by process name (.sexp lookup)
;;   - cast3c-compile-design!     Multi-process design compilation
;;
;; NOTE: This file uses cspc tag conventions throughout:
;;   (id sym) not (ident "str"), bare numbers not (int-lit N),
;;   (sequence ...) not (seq ...), (if ...) not (det-sel ...),
;;   (nondet-if ...) not (sel ...), (else ...) not (else-guard ...),
;;   (var1 (decl1 (id sym) type dir)) not (var-decl "name" type).
;;
;; The cast3c-specific modules (adapter, records, rangecheck, procedures,
;; tasks, topology) are compiled into the binary and already registered.
;; The cspc infrastructure (40+ pass files) is loaded by setup.scm.


;; ===================================================================
;; Diagnostic: find unexpected strings in S-expressions
;; ===================================================================
;; Walks an sexp tree and prints every string found with its path.
;; Helps identify where string names survive that should be symbols.

(define (cast3c-find-strings sexp label)
  (define count 0)
  (define (walk node parent-tag pos)
    (cond
      ((string? node)
       (set! count (+ count 1))
       (display (string-append
                  "  STRING: \"" node
                  "\" in (" (if parent-tag (symbol->string parent-tag) "?")
                  " pos=" (number->string pos) ")"))
       (newline))
      ((pair? node)
       (let ((tag (if (symbol? (car node)) (car node) #f)))
         (let loop ((items (cdr node)) (i 1))
           (if (pair? items)
               (begin
                 (walk (car items) tag i)
                 (loop (cdr items) (+ i 1)))))))
      (else #f)))
  (display (string-append "=== " label " ==="))
  (newline)
  (walk sexp #f 0)
  (display (string-append "=== " (number->string count) " string(s) ==="))
  (newline))

;; ===================================================================
;; Procedure skeleton table: separate from *the-func-tbl*
;; ===================================================================
;; Stores procedure skeleton entries (name → function entry) so the
;; lowering pass can emit (proc-call ...) and insert-proc-call-temps
;; can look up formal types.  Procedures are NOT in *the-func-tbl*.
;; Entry format: (function sym-name formals return-type (procedure-skeleton))
;; Formal types are stored in cspc format (convert-type-to-csp applied).

(define *the-proc-tbl* #f)

;; Convert formal types in a (formals ...) node to cspc format.
;; Formal format: (formal NAME TYPE) or (formal NAME DIR TYPE).
;; Preserves the name and direction; converts the type via
;; convert-type-to-csp so set-type, enum-type, etc. become
;; cspc integer types before reaching codegen-m3.
(define (cast3c-convert-formals-types formals-node)
  (if (not (and (pair? formals-node)
                (eq? (car formals-node) 'formals)))
      formals-node
      (cons 'formals
            (map (lambda (f)
                   (let* ((name (cadr f))
                          (rest (cddr f)))
                     (cond
                      ;; (formal NAME DIR TYPE) — dir is -, +, or +-
                      ((and (pair? rest)
                            (memq (car rest) '(- + +-))
                            (pair? (cdr rest)))
                       (let ((converted (convert-type-to-csp (cadr rest))))
                         `(formal ,name ,(car rest) ,converted)))
                      ;; (formal NAME TYPE)
                      ((pair? rest)
                       (let ((converted (convert-type-to-csp (car rest))))
                         `(formal ,name ,converted)))
                      ;; (formal NAME) — no type
                      (else f))))
                 (cdr formals-node)))))

(define (cast3c-proc-tbl-lookup sym-name)
  (if (not *the-proc-tbl*) '*hash-table-search-failed*
      (*the-proc-tbl* 'retrieve sym-name)))

(define (cast3c-is-procedure? sym-name)
  (and *the-proc-tbl*
       (not (eq? (cast3c-proc-tbl-lookup sym-name)
                 '*hash-table-search-failed*))))

;; ===================================================================
;; 1. Initialize cspc global state for a CHP-3 process
;; ===================================================================

(define (cast3c-init-globals! proc-name)
  ;; Process identity
  (set! *the-prog-name* proc-name)
  (set! *the-proc-type-name* proc-name)

  ;; Preserve func-tbl (tasks), struct-tbl, and proc-table (procedures)
  ;; across compilation units.
  (if (not *the-func-tbl*)
      (begin
        (set! *the-funcs* '())
        (set! *the-func-tbl* (make-object-hash-table
                               (lambda (x) (if (pair? x) (cadr x) ""))
                               '()))))
  (if (not *the-proc-tbl*)
      (set! *the-proc-tbl* (make-object-hash-table
                              (lambda (x) (if (pair? x) (cadr x) ""))
                              '())))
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

;; Transfer record types from the symtab to cspc's *the-struct-decls*.
;; cspc format: ((index . (name (decl1 (id field) type none) ...)) ...)
;; symtab format: ((name . ((fname offset width type) ...)) ...)
;; Field types in the symtab are raw (elaborator format); convert to
;; cspc format via convert-type-to-csp.
;; Can be called multiple times (idempotent — resets *the-struct-decls*).
(define (cast3c-register-structs-with-cspc!)
  (set! *the-struct-decls* '())
  (let ((idx 0))
    (for-each
     (lambda (entry)
       (let* ((name (car entry))
              (sym-name name)
              (fields (cdr entry))
              (cspc-fields
               (map (lambda (f)
                      (let* ((fname (car f))
                             (ftype (convert-type-to-csp (cadddr f))))
                        (list 'decl1
                              (make-id (if (string? fname) (string->symbol fname) fname))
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
     (symtab-all-record-types))))


;; Counter for anonymous inline record struct names.
(define *anon-struct-counter* 0)

;; Register an anonymous inline record type in the struct table.
;; fields: list of (decl1 (id name) type none ()) in cspc format.
;; Returns the generated struct name (symbol).
(define (cast3c-register-anon-struct! cspc-fields)
  (set! *anon-struct-counter* (+ *anon-struct-counter* 1))
  (let* ((name (string->symbol
                (string-append "anon_rec_" (number->string *anon-struct-counter*))))
         (structdecl (cons 'structdecl (cons name cspc-fields)))
         (idx (length *the-struct-decls*)))
    (set! *the-struct-decls*
          (cons (cons idx (cons name cspc-fields)) *the-struct-decls*))
    (if *the-struct-tbl*
        (*the-struct-tbl* 'add-entry! name structdecl))
    ;; Register field widths in the procedure signature imports so
    ;; cast3c -gen-types generates the required UIntN type modules.
    (for-each
     (lambda (f)
       (if (and (pair? f) (eq? (car f) 'decl1))
           (let ((ty (caddr f)))
             (if (and (integer-type? ty) (number? (integer-type-width ty)))
                 (let* ((w (integer-type-width ty))
                        (entry (if (integer-type-signed? ty)
                                   (cons 'SInt w) (cons 'UInt w))))
                   (if (not (member entry *procedure-signature-imports*))
                       (set! *procedure-signature-imports*
                             (cons entry *procedure-signature-imports*)))
                   (if (not (member entry *procedure-i3-imports*))
                       (set! *procedure-i3-imports*
                             (cons entry *procedure-i3-imports*))))))))
     cspc-fields)
    name))

;; --- Shared width helpers (used by type-bit-width, records, cspc) ---

;; Ceiling of log2(n), minimum 1.
(define (cast3c-ceiling-log2 n)
  (if (<= n 1) 1
      (let loop ((bits 0) (val 1))
        (if (>= val n) bits
            (loop (+ bits 1) (* val 2))))))

;; Two's-complement bit width for signed range [lo..hi].
(define (cast3c-signed-width lo hi)
  (let* ((neg-need (if (< lo 0) (cast3c-ceiling-log2 (- lo)) 0))
         (pos-need (if (> hi 0) (cast3c-ceiling-log2 (+ hi 1)) 0))
         (data-bits (max neg-need pos-need)))
    (max 1 (+ data-bits 1))))

;; Extract a numeric literal value, with basic arithmetic support.
;; Returns default if the expression is not a compile-time constant.
(define (cast3c-lit-value x default)
  (let ((v (cast3c-eval-const-expr x)))
    (if (number? v) v default)))

;; Evaluate a constant expression (for type widths).
;; Handles bare numbers, (id sym), and arithmetic operators.
(define (cast3c-eval-const-expr expr)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) #f)
    ;; (id sym) — identifier reference
    ((id? expr)
     (let* ((name (if (string? (id-name expr))
                      (string->symbol (id-name expr))
                      (id-name expr)))
            (c (symtab-const-value-strict name 0)))
       (if (and c (number? c)) c
           ;; Fallback: look up type width in symtab
           (let ((w (symtab-type-width name 0)))
             (if w w #f)))))
    ;; Arithmetic operators
    ((memq (car expr) '(div add sub mul exp / + - * ** %))
     (let ((a (cast3c-eval-const-expr (cadr expr)))
           (b (cast3c-eval-const-expr (caddr expr))))
       (if (and (number? a) (number? b))
           (case (car expr)
             ((div /) (quotient a b))
             ((add +) (+ a b))
             ((sub -) (- a b))
             ((mul *) (* a b))
             ((exp **) (expt a b))
             ((%) (remainder a b))
             (else #f))
           #f)))
    (else #f)))

;; Walk a cast3-file S-expression and extract all type-def nodes.
(define (cast3c-extract-type-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((type-def? sexp)
     (list sexp))
    (else
     (apply append (map cast3c-extract-type-defs (cdr sexp))))))

;; ===================================================================
;; 2. Build cspc cellinfo from CHP-3 port declarations
;; ===================================================================


;; Build a port-definition entry for cellinfo.
;; CHP-3: channels are generic.  The cspc type expression is stored
;; in the width-list position so codegen can derive the Type module.
(define (cast3c-make-port-def name dir cspc-type)
  (list 'port-definition name dir
        (list 'channel 'CAST3-GENERIC cspc-type 1 -1 'f '())))

(define (cast3c-build-cellinfo proc-name ports)
  ;; Build cellinfo matching cspc's expected format.
  ;; Port arrays emit a single port-definition with (array (range LO HI) CHANNEL)
  ;; type, matching the format cspc and codegen-m3 handle natively.
  (let* ((user-port-defs
          (map (lambda (port)
                 (let* ((name-raw (cadr port))
                        (name-sym (if (string? name-raw) (string->symbol name-raw) name-raw))
                        (dir  (case (caddr port)
                                ((-) 'in)
                                ((+) 'out)
                                ((+-) 'inout)
                                (else 'in)))
                        (ty   (cadddr port)))
                   ;; Check for array port type
                   (if (and (pair? ty) (eq? (car ty) 'array))
                       ;; Port array: emit single port-definition with
                       ;; (array (range LO HI) CHANNEL-DEF) wrapper
                       (let* ((bounds (array-type-bounds ty))
                              (lo   (cast3c-lit-value (car bounds) 0))
                              (hi   (cast3c-lit-value (cadr bounds) 0))
                              (elem (caddr bounds))
                              (scalar-def (cast3c-make-port-def
                                           name-sym dir (convert-type-to-csp elem)))
                              (chan-type (cadddr scalar-def)))
                         (list 'port-definition name-sym dir
                               (list 'array (list 'range lo hi) chan-type)))
                       ;; Scalar port
                       (cast3c-make-port-def name-sym dir (convert-type-to-csp ty)))))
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
      ((module? node)
       (set! mod-name (module-name node))
       ;; Recurse into module children to find chp, reveal, etc.
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))
      ((process-type? node)
       (set! ports (filter (lambda (p)
                             (and (pair? p) (eq? (car p) 'port)))
                           (process-type-children node))))
      ((eq? (car node) 'chp)
       ;; CHP block may have multiple children: declarations (type-def,
       ;; const-def, chp-proc-def) followed by the executable body.
       ;; Collect all children; if more than one, wrap in a sequence.
       (let ((children (cdr node)))
         (set! chp-body
               (if (null? (cdr children))
                   (car children)
                   (cons 'sequence children)))))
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

;; func-def accessors: use node-func-def.scm (func-def-name,
;; func-def-formals, func-def-ret-type, func-def-body).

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
    ((func-def? sexp) (list sexp))
    (else (apply append (map cast3c-extract-proc-defs (cdr sexp))))))

;; Extract func-external nodes (with binding) from a sexp tree
;; Format: (func-external "name" (formals ...) ret-type (binding "lang" "Module.Proc"))
(define (cast3c-extract-proc-externals sexp)
  (cond
    ((not (pair? sexp)) '())
    ((func-external? sexp) (list sexp))
    (else (apply append (map cast3c-extract-proc-externals (cdr sexp))))))

;; External procedure table: name → ("lang" "Module.Proc" formals ret-type)
(define *cast3c-external-table* '())

(define (cast3c-register-procs! sexp)
  ;; Register procedure skeletons in the proc-table.
  ;; Procedures are compiled as separate cspc compilation units.
  ;; Tasks go in the func-tbl for inlining by cspc's inline.scm.
  (let ((func-defs (cast3c-extract-proc-defs sexp)))
    (if (not *the-proc-tbl*)
        (set! *the-proc-tbl*
              (make-object-hash-table
               (lambda (x) (if (pair? x) (cadr x) ""))
               '())))
    (if (not (null? func-defs))
        (begin
          (for-each
           (lambda (fd)
             (let* ((name (func-def-name fd))
                    (sym-name (if (symbol? name) name (string->symbol name)))
                    (formals (cast3c-convert-formals-types
                              (func-def-formals fd)))
                    (ret-type-raw (func-def-ret-type fd))
                    (is-void-raw (or (null? ret-type-raw)
                                    (and (pair? ret-type-raw)
                                         (eq? (car ret-type-raw) 'void-type))))
                    (ret-type (if is-void-raw
                                 '()
                                 (convert-type-to-csp ret-type-raw)))
                    (skeleton `(function ,sym-name ,formals
                                         ,ret-type
                                         (procedure-skeleton))))
               (*the-proc-tbl* 'add-entry! sym-name skeleton)))
           func-defs)
          (display (string-append "cast3c: registered "
                                  (number->string (length func-defs))
                                  " procedure skeleton(s)"))
          (newline))))
    ;; Register external procedures (with M3 bindings)
    (let ((ext-defs (cast3c-extract-proc-externals sexp)))
      (for-each
       (lambda (fd)
         (let* ((name (func-def-name fd))
                (formals-node (func-def-formals fd))
                (ret-type (func-def-ret-type fd))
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
            (newline)))))

;; ===================================================================
;; Open-array formal registration for a specific procedure
;; ===================================================================
;; Populate *open-array-formals* (defined in cast3c-lower.scm) from
;; a procedure's formals node.  Called before lowering each procedure
;; so the lowerer can compile number(a)→a__len, etc.

(define (cast3c-register-open-array-formals! formals-node)
  (set! *open-array-formals* '())
  (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
      (for-each
       (lambda (f)
         (let* ((fname (cadr f))
                (rest (cddr f))
                (ftype (cond
                        ((null? rest) #f)
                        ((and (symbol? (car rest))
                              (memq (car rest) '(- + +-)))
                         (if (pair? (cdr rest)) (cadr rest) #f))
                        (else (car rest)))))
           (if (and (pair? ftype) (eq? (car ftype) 'open-array))
               (let ((sym (if (string? fname)
                              (string->symbol fname) fname)))
                 (set! *open-array-formals*
                       (cons sym *open-array-formals*))))))
       (cdr formals-node))))

;; ===================================================================
;; Constant substitution
;; ===================================================================

;; ===================================================================
;; Constant substitution
;; ===================================================================
;;
;; The const-def substitution pass is STILL NEEDED.  cspc's fold-constants
;; operates on the compiled internal representation, not the raw S-expression.
;; This pass converts (id X) → bare number N BEFORE the cspc pipeline starts.
;;
;; Constants are extracted from the sexp and stored in the symtab (frame 0)
;; via symtab-set!.  Interface-qualified constants are stored in the
;; interface's own frame.  The substitution reads them via
;; symtab-const-value-strict and symtab-qualified-const-value.

(define (cast3c-extract-const-value sexp)
  ;; Get the numeric value from a const-def value sexp.
  (cond
    ((number? sexp) sexp)
    ((boolean? sexp) sexp)
    ((and (pair? sexp) (eq? (car sexp) 'bool-lit)) (cadr sexp))
    (else sexp)))

(define (cast3c-extract-const-defs sexp)
  (cond
    ((not (pair? sexp)) '())
    ((const-def? sexp)
     (let* ((raw-name (const-def-name sexp))
            (name (cond
                    ((id? raw-name)
                     (id-name raw-name))
                    ((string? raw-name) (string->symbol raw-name))
                    ((symbol? raw-name) raw-name)
                    (else raw-name))))
       (list (cons name (cast3c-extract-const-value (const-def-expr sexp))))))
    (else (apply append (map cast3c-extract-const-defs (cdr sexp))))))

;; Substitute known constants (from an alist of name→value) into an
;; expression sexp.  Also folds simple arithmetic if both sides are
;; literal after substitution.
(define (cast3c-fold-iface-const expr scope)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) expr)
    ((and (id? expr) (id-name expr))
     (let ((hit (assoc (id-name expr) scope)))
       (if (and hit (number? (cdr hit)))
           (cdr hit)
           expr)))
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
    (else (map (lambda (x) (cast3c-fold-iface-const x scope)) expr))))

;; Extract interface-level constants and store them in the symtab.
;; For each (interface "Name" ...), collect const-def children,
;; resolve computed values iteratively, and store via symtab-set!
;; in the interface's own scope frame.
(define (cast3c-register-iface-constants! sexp)
  (cond
    ((not (pair? sexp)) #f)
    ((interface? sexp)
     (let* ((name (interface-name sexp))
            (body (interface-body sexp))
            (consts (filter const-def? body))
            ;; Build alist iteratively: each const can reference earlier ones.
            (alist (let loop ((remaining consts) (acc '()))
                     (if (null? remaining)
                         (reverse acc)
                         (let* ((cd (car remaining))
                                (raw-cname (const-def-name cd))
                                (cname (if (id? raw-cname)
                                           (id-name raw-cname)
                                           (if (string? raw-cname)
                                               (string->symbol raw-cname)
                                               raw-cname)))
                                (raw-val (const-def-expr cd))
                                (subst-val (cast3c-fold-iface-const raw-val acc))
                                (val (cast3c-extract-const-value subst-val)))
                           (loop (cdr remaining)
                                 (cons (cons cname val) acc))))))
            ;; Find the interface's scope frame in the symtab
            (frame-id (symtab-scope-for name)))
       (if (and frame-id (not (null? alist)))
           (for-each (lambda (entry)
                       (symtab-set! (car entry) frame-id 'const-def (cdr entry))
                       ;; Also register in frame 0 so cast3c-substitute-constants
                       ;; can resolve bare (id NAME) references in type expressions.
                       (symtab-set! (car entry) 0 'const-def (cdr entry)))
                     alist))
       (if (not (null? alist))
           (length alist)
           0)))
    (else (let ((n 0))
            (for-each (lambda (child)
                        (let ((r (cast3c-register-iface-constants! child)))
                          (if (number? r) (set! n (+ n r)))))
                      (cdr sexp))
            n))))

;; Extract const-def nodes from sexp, store in symtab frame 0,
;; resolve computed constants, and handle special cases.
(define (cast3c-register-constants! sexp)
  (let ((consts (cast3c-extract-const-defs sexp)))
    ;; Store flat constants in symtab frame 0
    (for-each (lambda (entry)
                (symtab-set! (car entry) 0 'const-def (cdr entry)))
              consts)
    ;; Store interface constants in their respective scope frames
    (let ((n-iface (cast3c-register-iface-constants! sexp)))
      ;; Extract set-literal const-defs from parsed import files.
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
                                    (or (interface? item)
                                        (module? item)))
                               (for-each
                                (lambda (decl)
                                  (if (const-def? decl)
                                      (let* ((raw-n (const-def-name decl))
                                             (dn (cond
                                                   ((id? raw-n)
                                                    (id-name raw-n))
                                                   ((string? raw-n) (string->symbol raw-n))
                                                   ((symbol? raw-n) raw-n)
                                                   (else raw-n))))
                                        (if (and (symbol? dn)
                                                 (pair? (const-def-expr decl))
                                                 (eq? (car (const-def-expr decl)) 'set-literal)
                                                 (not (symtab-const-value dn 0)))
                                            (symtab-set! dn 0 'const-def (const-def-expr decl))))))
                                (cddr item)))
                           (walk (cdr items))))))))
           (*elab-parsed-files* 'keys)))
      ;; N = wordsize alias for generic parameter resolution
      (let ((ws (symtab-const-value 'wordsize 0)))
        (if (and ws (number? ws)
                 (not (symtab-const-value 'N 0)))
            (symtab-set! 'N 0 'const-def ws)))
      ;; Post-process: evaluate computed constants iteratively.
      ;; Walk frame 0's const-def bindings, resolve non-numeric values.
      (let resolve-loop ((changed #t) (iters 0))
        (if (and changed (< iters 10))
            (let ((any-changed #f))
              (if *symtab-frames*
                  (let ((frame (vector-ref *symtab-frames* 0)))
                    (if frame
                        (for-each
                         (lambda (binding)
                           (if (and (pair? binding) (eq? (cadr binding) 'const-def))
                               (let ((val (caddr binding)))
                                 (if (and (pair? val) (not (number? val))
                                          (not (eq? (car val) 'set-literal)))
                                     (let ((ev (cast3c-eval-const-expr val)))
                                       (if (and (number? ev) (not (equal? ev val)))
                                           (begin (set! any-changed #t)
                                                  (set-car! (cddr binding) ev))))))))
                         (frame-bindings frame)))))
              (resolve-loop any-changed (+ iters 1)))))
      (if (not (null? consts))
          (begin
            (display (string-append "cast3c: registered "
                                    (number->string (length consts))
                                    " constant(s)"))
            (newline)))
      (if (and (number? n-iface) (> n-iface 0))
          (begin
            (display (string-append "cast3c: registered "
                                    (number->string n-iface)
                                    " interface constant(s)"))
            (newline))))))

;; Substitute (id sym) with constant value where sym is a known constant.
;; Also resolve (member-access (id Intf) field) for interface-qualified
;; constants: `Width.W` → bare number.
;; Reads all constants from the symtab (populated by elaboration).
(define (cast3c-substitute-constants sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (id sym) where sym is a constant → bare number
    ((and (id? sexp)
          (id-name sexp))
     (let* ((k (id-name sexp))
            (val (symtab-const-value-strict k 0)))
       (if (and val (number? val))
           val
           sexp)))
    ;; (member-access (id Intf) field) — qualified constant
    ((and (member-access? sexp)
          (id? (member-access-base sexp))
          (id-name (member-access-base sexp))
          (member-access-field sexp))
     (let* ((intf-name (id-name (member-access-base sexp)))
            (member    (let ((m (member-access-field sexp)))
                         (if (string? m) (string->symbol m) m)))
            (val (symtab-qualified-const-value intf-name member 0)))
       (if (and val (number? val))
           val
           (map cast3c-substitute-constants sexp))))
    ;; Recurse
    (else (map cast3c-substitute-constants sexp))))

;; Substitute enum value references with integer literals.
;; Handles two forms:
;;   (member-access (id T) value) — qualified enum access (T.value)
;;   (id sym) — bare enum name (legacy, pre-scoped-enum code)
;; The elaborator now enforces qualified access (T.value), but bare names
;; may still appear in legacy designs.  Run AFTER symtab is loaded.

;; Helper: look up a value-name in a named enum type via symtab.
;; symtab-enum-val-lookup and symtab-lookup-enum-constant are now
;; in cast3c-symtab.scm (available to all downstream modules).

(define (cast3c-substitute-enum-refs sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; (member-access (id T) value) — qualified enum access
    ((and (member-access? sexp)
          (id? (member-access-base sexp))
          (id-name (member-access-base sexp))
          (member-access-field sexp))
     (let* ((type-name (id-name (member-access-base sexp)))
            (value-name (member-access-field sexp))
            ;; If this is a T_enum type and there's a T_repr with
            ;; explicit encoding, use the repr's encoding value
            ;; (the hardware value) rather than the ordinal.
            (type-str (if (symbol? type-name) (symbol->string type-name) type-name))
            (repr-name (let ((len (string-length type-str)))
                         (if (and (> len 5)
                                  (string=? (substring type-str (- len 5) len)
                                            "_enum"))
                             (string-append (substring type-str 0 (- len 5))
                                            "_repr")
                             #f)))
            (repr-val (and repr-name
                           (symtab-enum-val-lookup repr-name value-name)))
            (val (or repr-val (symtab-enum-val-lookup type-name value-name))))
       (if val
           val
           (map cast3c-substitute-enum-refs sexp))))
    ;; (id sym) — bare enum name: search all symtab frames
    ((and (id? sexp)
          (id-name sexp))
     (let ((hit (symtab-lookup-enum-constant (id-name sexp))))
       (if hit (cdr hit) sexp)))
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
         (if (id? id-node)
             (cond
               ((and (pair? ty) (eq? (car ty) 'structure))
                (let ((var-name (id-name id-node))
                      (rec-name (caddr ty)))
                  (set! result
                        (cons (cons var-name
                                    (if (string? rec-name)
                                        (string->symbol rec-name)
                                        rec-name))
                              result))))
               ;; Also track array-typed vars for skip-zero-init
               ((and (pair? ty) (eq? (car ty) 'array))
                (set! result
                      (cons (cons (id-name id-node) '__array__)
                            result)))))))
      (else (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
  (walk body)
  result)

;; Look up which record type a variable has
(define (cast3c-var-record-type-map var-name var-map)
  ;; Normalize to symbol for lookup
  (let ((entry (assoc (if (string? var-name)
                          (string->symbol var-name) var-name) var-map)))
    (if entry (cdr entry) #f)))

;; cast3c-normalize-booleans: DELETED.
;; Booleans are booleans throughout.  The codegen handles (boolean ...)
;; types natively via m3-compile-boolean-assign (CspBoolean = M3 BOOLEAN).
;; Boolean formals use CspBoolean.T.  Integer-context use of booleans
;; emits ORD().  Guard variables keep their boolean type.


;; Build cspc program text for a procedure body.
;; Parameters are NOT included (they go in *the-inits*).
;; Includes parameter declarations (for type info), the return-value
;; declaration, and the body.  Parameters are also in *the-initvars*
;; to prevent patch-uninitialized-uses from patching them.
;; IMPORTANT: formals-node types must ALREADY be in cspc format
;; (converted at the compilation loop entry point, line 1465).
;; ret-type is still RAW — converted here for the pipeline var1.
(define (cast3c-build-proc-text name formals-node ret-type cspc-body)
  (let* ((param-vars (cast3c-build-param-var1s formals-node))
         (ret-sym (if (string? name) (string->symbol name) name))
         (is-void (or (null? ret-type)
                      (and (pair? ret-type)
                           (eq? (car ret-type) 'void-type))))
         (ret-var (if is-void
                      '()
                      (list (list 'var1
                                  (list 'decl1 (make-id ret-sym)
                                        (convert-type-to-csp ret-type)
                                        'none))))))
    (cons 'sequence (append param-vars ret-var (list cspc-body)))))

;; Build var1 nodes for parameters (type declarations for the pipeline).
;; Formals can be (formal "name" type) or (formal "name" dir type)
;; where dir is -, +, or +-.
;; For open-array formals, also emits a var1 for the hidden length
;; parameter (a__len : INTEGER) immediately after the array formal.
;; IMPORTANT: formals-node types must ALREADY be in cspc format
;; (converted at line 1465 in cast3c-compile-all-procedures).
(define (cast3c-build-param-var1s formals-node)
  (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
      (apply append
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
                      (sym (if (string? fname) (string->symbol fname) fname))
                      (param-var1
                       (list 'var1 (list 'decl1 (make-id sym) ftype 'none)))
                      ;; Hidden length param for open-array formals
                      (is-open-array (and (pair? ftype)
                                         (eq? (car ftype) 'open-array)))
                      (len-var1
                       (if is-open-array
                           (list (list 'var1
                                       (list 'decl1
                                             (make-id (open-array-len-sym sym))
                                             (list 'integer #f #f 32
                                                   (list 'range 0 4294967295))
                                             'none)))
                           '())))
                 (cons param-var1 len-var1)))
             (cdr formals-node)))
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
     ((chp-task-def? node) (list node))
     ((chp-proc-def? node) (list node))
     (else (apply append (map extract-tasks (cdr node))))))

  (define *strip-sentinel* (list 'STRIPPED))  ;; unique sentinel

  (define (strip-tasks node)
    ;; Remove chp-task-def and chp-proc-def nodes from the tree.
    ;; Uses a unique sentinel (not #f) so filter doesn't remove
    ;; legitimate #f values in type fields like (integer #f #f 8 ()).
    (cond
     ((not (pair? node)) node)
     ((chp-task-def? node) *strip-sentinel*)
     ((chp-proc-def? node) *strip-sentinel*)
     (else
      (let ((children (filter (lambda (c) (not (eq? c *strip-sentinel*)))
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
             (let* ((is-proc (chp-proc-def? td))
                    (name (if is-proc
                              (chp-proc-def-name td)
                              (chp-task-def-name td)))
                    (sym-name (if (string? name)
                                  (string->symbol name) name))
                    (formals-node (if is-proc
                                     (chp-proc-def-formals td)
                                     (chp-task-def-formals td)))
                    (ret-type-raw (if is-proc
                                     (chp-proc-def-ret-type td)
                                     (chp-task-def-ret-type td)))
                    (body-raw (if is-proc
                                  (chp-proc-def-body td)
                                  (chp-task-def-body td)))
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
                                                         (convert-type-to-csp ftype-raw))))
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
                                       (list 'decl1 (make-id sym) cspc-type cspc-dir '())))
                                   (cdr formals-node)))
                         '(())))
                    ;; Convert return type
                    (is-void (or (null? ret-type-raw)
                                 (and (pair? ret-type-raw)
                                      (eq? (car ret-type-raw) 'void-type))))
                    (cspc-ret (if is-void '()
                                 (convert-type-to-csp ret-type-raw)))
                    ;; Convert task body through lowering pass.
                    (inner-body body-raw)
                    (body-const (cast3c-substitute-constants inner-body))
                    (cspc-body (chp3-lower body-const name))
                    ;; Build the function entry.
                    ;; Procedures → proc-table (separate from func-tbl)
                    ;; Tasks → func-tbl (for inlining)
                    ;; Proc-tbl entries store formals with types
                    ;; converted to cspc format (set-type → bits[N],
                    ;; etc.) so codegen-m3 sees only cspc types.
                    ;; Task entries store cspc-converted formals for
                    ;; inlining by inline.scm.
                    (func-entry `(function ,sym-name
                                           ,(if is-proc
                                                (cast3c-convert-formals-types
                                                 formals-node)
                                                cspc-formals)
                                           ,(if is-proc
                                                ret-type-raw
                                                cspc-ret)
                                           ,(if is-proc
                                                '(procedure-skeleton)
                                                cspc-body))))
               (begin
                 ;; Procedures → proc-tbl only.
                 ;; Tasks → func-tbl (for inlining by inline.scm).
                 (if is-proc
                     (*the-proc-tbl* 'add-entry! sym-name func-entry)
                     (*the-func-tbl* 'add-entry! sym-name func-entry))
                 (display (string-append "cast3c: registered "
                                         (if is-proc "procedure " "task ")
                                         name))
                 (newline))))
           tasks)
          ;; Save chp-proc-def nodes for compilation by the
          ;; per-procedure compilation loop.
          (set! *chp-local-proc-defs*
                (filter chp-proc-def?
                        tasks))
          ;; Return body with tasks/procs stripped.
          ;; If the entire body was proc/task defs (no executable code),
          ;; strip-tasks returns #f — convert to 'skip.
          (let ((result (strip-tasks chp-body)))
            (if (eq? result *strip-sentinel*) 'skip result))))))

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
        ((eq? (car node) 'var1)
         (let* ((decl (cadr node))
                (id-node (cadr decl))  ;; (id sym) or bare symbol
                (sym (if (id? id-node) (id-name id-node) id-node))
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
        ((named-type? node)
         (let ((n (named-type-name node)))
           (set! refs (cons n refs))))
        ((id? node)
         (let ((n (id-name node)))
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
        ((eq? (car node) 'var1)
         (let* ((decl (cadr node))
                (id-node (cadr decl))
                (sym (if (id? id-node)
                         (id-name id-node) id-node)))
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
       (let* ((name (func-def-name fd))
              (sym (if (string? name) (string->symbol name) name))
              (formals-node (func-def-formals fd))
              (body (func-def-body fd))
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
               (let* ((name (func-def-name fd))
                      (body (func-def-body fd))
                      (my-captures (cdr (assoc name *procedure-captures*)))
                      (formal-names (cast3c-formal-names (func-def-formals fd)))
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
        ((or (apply? node)
             (eq? (car node) 'proc-call))
         (let* ((raw (if (apply? node)
                         (apply-callee node)
                         (cadr node)))
                (target (cond ((id? raw) (id-name raw))
                              ((and (pair? raw) (eq? (car raw) 'ident))
                               (cadr raw))
                              (else raw))))
           (set! procs (cons target procs))))
        (else (for-each walk (cdr node)))))
    (walk body)
    procs))

;; Phase 2a: extend formals with captured variables.
(define (cast3c-lift-formals fd captures)
  (let* ((formals-node (func-def-formals fd))
         (extra-formals
          (map (lambda (cap)
                 (let ((ty (cdr (assq cap *procedure-capture-types*))))
                   (list 'formal (symbol->string cap) '+- ty)))
               captures))
         (new-formals
          (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
              (append formals-node extra-formals)
              (cons 'formals extra-formals))))
    ;; Return modified func-def: (func-def name new-formals ret-type body)
    (make-func-def (func-def-name fd) new-formals
                   (func-def-ret-type fd) (func-def-body fd))))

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
    ((or (apply? tree) (eq? (car tree) 'proc-call))
     (let* ((raw (if (apply? tree) (apply-callee tree) (cadr tree)))
            (target (cond ((id? raw) (id-name raw))
                          ((and (pair? raw) (eq? (car raw) 'ident)) (cadr raw))
                          (else raw)))
            (caps (assoc target *procedure-captures*)))
       (if (and caps (not (null? (cdr caps))))
           ;; Append captured variable references as extra actuals.
           (append tree
                   (map (lambda (sym) (make-id sym))
                        (cdr caps)))
           tree)))
    (else (map cast3c-rewrite-proc-calls tree))))

;; Compile all CHP-3 procedure declarations in a sexp.
;; Returns accumulated M3 PROCEDURE text as a string.
(define (cast3c-compile-all-procedures sexp)
  ;; Clear procedure-signature import accumulators before compiling procedures.
  (set! *procedure-signature-imports* '())
  (set! *procedure-i3-imports* '())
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
                      (let ((name (func-def-name fd)))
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
                       (let* ((name (func-def-name fd))
                              (caps-entry (assoc name *procedure-captures*))
                              (caps (if caps-entry (cdr caps-entry) '())))
                         (if (null? caps) fd
                             (let ((lifted (cast3c-lift-formals fd caps)))
                               (cast3c-update-skeleton! name (func-def-formals lifted))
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
                           (let* ((name (func-def-name fd))
                                  (body (func-def-body fd))
                                  (new-body (cast3c-rewrite-proc-calls body)))
                             (if (eq? body new-body) fd
                                 ;; Reconstruct func-def with new body
                                 (make-func-def
                                       (func-def-name fd)
                                       (func-def-formals fd)
                                       (func-def-ret-type fd)
                                       new-body)))))
                     func-defs)))
        ;; Rewrite call sites in the process body (sexp) will happen
        ;; in the caller (cast3c-compile-sexp!) after this function returns.
        (let loop ((defs func-defs) (acc ""))
          (if (null? defs)
              acc
              (let* ((fd (car defs))
                     (name (func-def-name fd))
                     (formals-node-raw (func-def-formals fd))
                     ;; Resolve named types in formals so the pipeline sees
                     ;; concrete types (e.g., bits[32]) instead of (id word).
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
                                                (resolved (convert-type-to-csp raw-type)))
                                           (append (list 'formal)
                                                   (list-head parts type-pos)
                                                   (list resolved)))
                                         f)))
                                 (cdr formals-node-raw)))
                          formals-node-raw))
                     (ret-type-raw (func-def-ret-type fd))
                     (ret-type (if (pair? ret-type-raw)
                                   (convert-type-to-csp ret-type-raw)
                                   ret-type-raw))
                     (body-raw (func-def-body fd))
                     (body-const (cast3c-substitute-constants body-raw))
                     ;; Register open-array formals BEFORE lowering
                     ;; so number(a)/first(a)/last(a) compile correctly.
                     (_oaf (cast3c-register-open-array-formals! formals-node))
                     (cspc-body (chp3-lower body-const name))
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
                ;; Include hidden __len params for open-array formals.
                (let ((param-names
                       (if (and (pair? formals-node)
                                (eq? (car formals-node) 'formals))
                           (apply append
                             (map (lambda (f)
                                    (let* ((fn (cadr f))
                                           (sym (if (string? fn)
                                                    (string->symbol fn) fn))
                                           (rest (cddr f))
                                           (ftype (cond
                                                   ((null? rest) #f)
                                                   ((and (symbol? (car rest))
                                                         (memq (car rest) '(- + +-)))
                                                    (if (pair? (cdr rest)) (cadr rest) #f))
                                                   (else (car rest)))))
                                      (if (and (pair? ftype)
                                               (eq? (car ftype) 'open-array))
                                          (list sym (open-array-len-sym sym))
                                          (list sym))))
                                  (cdr formals-node)))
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
                ;; Protect recv target variables
                (let ((rvs (cast3c-extract-recv-vars *the-text*)))
                  (if (pair? rvs)
                      (set! *the-initvars* (append *the-initvars* rvs))))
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

  ;; --- DIAGNOSTIC: dump strings at entry ---
  (cast3c-find-strings sexp "A: raw sexp (input to cast3c-compile-sexp!)")

  ;; Step 0: Task inlining is handled at Step 1a by
  ;; cast3c-register-and-strip-tasks! which registers tasks in
  ;; *the-func-tbl* for inlining by cspc's inline.scm.
  (let ((sexp sexp))

  ;; Step 0a: Register constants into the symtab and substitute references.
  (cast3c-register-constants! sexp)
  (let ((sexp (cast3c-substitute-constants sexp)))
  ;; Step 0a2: Register procedure skeletons in proc-tbl.
  ;; Task/function inlining is handled by cspc's inline.scm.
  (cast3c-register-procs! sexp)
  (let ((sexp sexp)) ;; preserve let-chain for downstream scope

  ;; Step 0b2: Register record types with cspc from the symtab.
  ;; The symtab (populated by the elaborator) is the authority on
  ;; record type layouts.  Register before the pipeline runs (which
  ;; needs *the-struct-tbl* for derive-type on member-access expressions).
  (if (not (null? (symtab-all-record-types)))
      (cast3c-register-structs-with-cspc!))

  ;; Step 0c: Substitute enum-value references.  The symtab knows
  ;; every enum member's encoded integer value.  Replace bare
  ;; (id OP_SPECIAL) refs in the body with bare numbers so cspc sees
  ;; concrete numeric constants.  This is what allows MIPS specs to
  ;; use enum representations rather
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
    ;; --- DIAGNOSTIC: dump strings in chp-body ---
    (if chp-body
        (begin
          (cast3c-find-strings chp-body "B: chp-body (after extraction)")
          ;; Dump subtrees containing "MASK"
          (define (find-mask node)
            (cond
              ((string? node) (string=? node "MASK"))
              ((pair? node) (or (find-mask (car node)) (find-mask (cdr node))))
              (else #f)))
          (define (dump-mask-parents node)
            (if (pair? node)
                (begin
                  (if (find-mask node)
                      (if (and (pair? node) (symbol? (car node))
                               (memq (car node) '(member-access qualified)))
                          (begin
                            (display "  MASK-PARENT: ")
                            (write node)
                            (newline))))
                  (for-each dump-mask-parents (if (pair? (cdr node)) (cdr node) '())))))
          (dump-mask-parents chp-body)))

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

      ;; Step 4: Lower CHP body to cspc format.
      (let ((cspc-body (chp3-lower chp-body proc-name)))
        ;; --- DIAGNOSTIC: dump strings in lowered body ---
        (cast3c-find-strings cspc-body "C: cspc-body (after lowering)")
        (display "cast3c: lowering complete")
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
                                                  (ftype (convert-type-to-csp (cadddr f))))
                                             (list 'decl1
                                                   (make-id (if (string? fname)
                                                                (string->symbol fname) fname))
                                                   ftype
                                                   'none
                                                   '())))
                                         fields)))))
                    (symtab-all-record-types))))
          ;; Also prepend any anonymous inline record structs that were
          ;; registered during convert-type-to-csp via
          ;; cast3c-register-anon-struct!.
          (let* ((anon-decls
                  (filter (lambda (entry)
                            (let ((name (cadr entry)))
                              (and (symbol? name)
                                   (let ((s (symbol->string name)))
                                     (and (> (string-length s) 9)
                                          (string=? (substring s 0 9) "anon_rec_"))))))
                          *the-struct-decls*))
                 (anon-structdecls
                  (map (lambda (entry)
                         (cons 'structdecl (cdr entry)))
                       anon-decls))
                 (all-struct-decls (append struct-decls anon-structdecls)))
            (set! cspc-body
                  (if (null? all-struct-decls)
                      cspc-body
                      (cons 'sequence (append all-struct-decls (list cspc-body)))))))
        (set! *the-text* (simplify-stmt cspc-body))
        ;; Remove initialization assignments for proc-call VAR args.
        ;; Extract proc-call vars NOW (before Step 5b) so we know
        ;; which variables to protect from constant folding.
        (if (chp3-mode?)
            (let ((pcv (cast3c-extract-proc-call-vars *the-text*)))
              (if (pair? pcv)
                  (set! *the-initvars* (append *the-initvars* pcv)))))
        ;; Protect recv target variables: their frame types must
        ;; match channel types exactly (M3 VAR formal type equality).
        (if (chp3-mode?)
            (let ((rvs (cast3c-extract-recv-vars *the-text*)))
              (if (pair? rvs)
                  (set! *the-initvars* (append *the-initvars* rvs)))))
        ;; Fix TYPE-as-value in implement-local-if guards.
        (if (chp3-mode?)
            'ok)  ;; cast3c-fix-outer-guard removed (issue #13)
        (set! text0 *the-text*)

        ;; Dump text0 (IR fed to cspc) for debugging
        (let ((csp-file (string-append *build-dir*
                          "m3__" proc-name ".csp")))
          (call-with-output-file csp-file
            (lambda (port)
              (write text0 port)
              (newline port))))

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
                             (and (pair? d) (module? d)))
                           decls))
         (count    (length modules)))
    (display (string-append
              "cast3c: expanded to " (number->string count)
              " concrete module(s)"))
    (newline)
    (for-each
     (lambda (mod)
       (let ((mod-name (module-name mod)))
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
  (let* ((mod-name (module-name mod))
         (decls    (cdr full-file))
         (iface    (let loop ((rest decls))
                     (cond
                       ((null? rest) #f)
                       ((and (pair? (car rest))
                             (interface? (car rest))
                             (equal? (interface-name (car rest)) mod-name))
                        (car rest))
                       (else (loop (cdr rest))))))
         ;; Include ALL interfaces (not just the matching one) so
         ;; that qualified constant references like `Width.W` can be
         ;; resolved via the symtab even when they come from a
         ;; DIFFERENT interface in the same file.
         (all-ifaces (filter
                      (lambda (d)
                        (and (pair? d) (interface? d)))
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
         (tmpdir (let ((t (Env.Get "TMPDIR")))
                   (if (and (string? t) (> (string-length t) 0)) t "/tmp")))
         (tmp (string-append tmpdir "/cast3c-parse-output.sexp"))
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
;; 6. cast3c -c entry point: compile a single .cast3 file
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
         (parser (string-append cast3-root "/parse/" *target* "/cast3fe")))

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
             ;; 5a. Serialize elaborator symbol table (purely additive)
             (_symtab (if *elab-global-env*
                          (let ((root-name (let ((items (cdr parsed)))
                                            (let find ((rest items))
                                              (cond ((null? rest) "root")
                                                    ((and (pair? (car rest))
                                                          (memq (car (car rest))
                                                                '(module interface)))
                                                     (sexp-name (cadr (car rest))))
                                                    (else (find (cdr rest))))))))
                            (symtab-load! (serialize-symbol-table
                                           *elab-global-env* root-name)))
                          #f))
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
        ;; --- DIAGNOSTIC: dump strings in flat-design ---
        (cast3c-find-strings flat "D: flat-design (elaborated)")
        (display "cast3c -c: compiling...") (newline)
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
;; Save proc-call argument lists from the text tree BEFORE the
;; Insert temporaries for proc-call VALUE args and return values.
;; For each VALUE arg, create a temp with the formal's declared type.
;; For return values where the declared return type is unbounded,
;; create a return temp.  The pipeline compiles the assignments and
;; handles type conversion (mask, native→dynamic, etc.).
(define *cast3c-pct-counter* 0)

(define (cast3c-insert-proc-call-temps tree)
  (define (lookup-func name)
    ;; Look up in proc-tbl first (procedures), then func-tbl (tasks).
    (let* ((sym (if (string? name) (string->symbol name) name))
           (entry (if *the-proc-tbl*
                      (*the-proc-tbl* 'retrieve sym)
                      '*hash-table-search-failed*)))
      (if (and (pair? entry)
               (not (eq? entry '*hash-table-search-failed*))
               (eq? (car entry) 'function))
          entry
          ;; Fall back to func-tbl for tasks
          (if *the-func-tbl*
              (let ((e2 (*the-func-tbl* 'retrieve sym)))
                (if (and (pair? e2)
                         (not (eq? e2 '*hash-table-search-failed*))
                         (eq? (car e2) 'function)
                         (>= (length e2) 4))
                    e2 #f))
              #f))))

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
                (convert-type-to-csp rt) #f))
          #f)))

  (define (formal-is-value? f)
    (let ((rest (cddr f)))
      (or (null? rest)
          (not (memq (car rest) '(+ +-))))))

  ;; Extract declared type from a formal node.  Formals in the
  ;; proc-tbl are already in cspc format (convert-type-to-csp
  ;; applied by cast3c-convert-formals-types), so return as-is.
  (define (formal-declared-type f)
    (if (< (length f) 3) #f
        (let ((rest (cddr f)))
          (cond ((null? rest) #f)
                ((memq (car rest) '(- + +-))
                 (if (pair? (cdr rest)) (cadr rest) #f))
                (else
                 (let ((ty (car rest)))
                   (if (pair? ty) ty #f)))))))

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
                              (cons (make-id tmp) new-args)
                              (append pre
                                (list (list 'var1 (list 'decl1
                                        (make-id tmp) ftype 'none))
                                      (make-assign (make-id tmp) a)))))
                      (loop (cdr as)
                            (if (pair? fs) (cdr fs) '())
                            (cons a new-args) pre))))))))

  (define (walk node)
    (cond
     ((not (pair? node)) node)
     ;; (assign lhs (proc-call ...))
     ((and (assign? node)
           (pair? (assign-rhs node))
           (eq? (car (assign-rhs node)) 'proc-call))
      (let* ((result (transform-pc (assign-rhs node)))
             (new-pc (car result))
             (pre (cdr result))
             (pc-name (cadr (assign-rhs node)))
             (ret-type (get-return-type pc-name))
             ;; Always insert a return-type temp when the procedure has
             ;; a typed return.  The temp gets the procedure's native type;
             ;; the subsequent assignment to the frame variable goes through
             ;; codegen's normal type coercion (NativeInt ↔ DynamicInt).
             (need-ret (and ret-type (pair? ret-type)
                            (or (integer-type? ret-type)
                                (boolean-type? ret-type)))))
        (if (and (null? pre) (not need-ret))
            node
            (if need-ret
                (let ((rtmp (make-tmp)))
                  (cons 'sequence
                        (append pre
                          (list (list 'var1 (list 'decl1
                                  (make-id rtmp) ret-type 'none))
                                (make-assign (make-id rtmp) new-pc)
                                (make-assign (assign-lhs node) (make-id rtmp))))))
                (cons 'sequence
                      (append pre
                        (list (make-assign (assign-lhs node) new-pc))))))))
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
   ((apply? tree)
    ;; (apply (id name) arg1 arg2 ...)
    (let ((name-node (apply-callee tree)))
      (if (id? name-node)
          (list (cons (id-name name-node) (apply-args tree)))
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
                                      (id? orig))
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
        (apply? tree))
    ;; Extract ident arguments from args
    (let ((args (if (apply? tree)
                    (apply-args tree)   ;; (apply (id name) arg1 arg2 ...)
                    (cddr tree))))      ;; (proc-call name arg1 arg2 ...)
      (apply append
             (map (lambda (a)
                    (cond ((id? a)
                           (list (id-name a)))
                          ((and (array-access? a)
                                (id? (array-access-base a)))
                           (list (id-name (array-access-base a))))
                          (else (cast3c-extract-proc-call-vars a))))
                  args))))
   (else
    (apply append (map cast3c-extract-proc-call-vars (cdr tree))))))

;; Extract variable names that are recv targets.
;; recv format: (recv (id port) (id var))
;; These must use declared types in the frame so UIntNChan.Recv's
;; VAR formal gets an exact type match (M3 requires type equality).
(define (cast3c-extract-recv-vars tree)
  (cond
   ((not (pair? tree)) '())
   ((recv? tree)
    (let ((var (recv-var tree)))
      (if (id? var) (list (id-name var)) '())))
   (else
    (apply append (map cast3c-extract-recv-vars (cdr tree))))))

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
