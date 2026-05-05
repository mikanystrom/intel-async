;; cast3c.scm — CHP-3 to Modula-3 compiler driver
;;
;; Phase A3+C1+C2+D1+D2+E+F: Load a CHP-3 flat-design S-expression
;; and compile it through cspc's 9-pass pipeline to generate Modula-3
;; code.  Procedure declarations are compiled to M3 PROCEDUREs and
;; emitted before the process body (Phase C1+C2).
;; Task definitions are inlined at the call site before adapter
;; conversion (Phase D1+D2).
;; Multi-process topology (Phase F) extracts channel and instance
;; declarations from subcells blocks and generates a top-level M3
;; module that wires processes together.
;;
;; Usage (from mscheme):
;;   (load "cast3c.scm")
;;   (cast3c-compile! "Buffer")   ;; compile the buffer process
;;
;; Or from the command line:
;;   mscheme -e '(load "cast3c.scm") (cast3c-compile! "Buffer")'
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Load dependencies
;; ===================================================================

;; Load the adapter (CHP-3 → cspc format converter).
;; The adapter defines cast3c-convert-stmt, cast3c-convert-expr, etc.
;; (prefixed to avoid collision with cspc's own convert-stmt/convert-expr).
(load "cast3c-adapter.scm")

;; Load record/enum type compilation (Phase E).
;; Handles record field layout, pack/unpack, and enum constants.
(load "cast3c-records.scm")

;; Load range-check insertion (Phase B3).
;; Type predicates and range-check emission for checked types
;; (nat[lo..hi], int[lo..hi]).
(load "cast3c-rangecheck.scm")

;; Procedure compilation: procedure bodies go through the cspc
;; pipeline as separate compilation units (see procedure-compilation.tex).
;; Task inlining: tasks are registered in *the-func-tbl* and inlined
;; by cspc's inline-evals (inline.scm).

;; Load multi-process topology extraction and top-level M3 generation
;; (Phase F).  Extracts channels, instances, and port bindings from
;; the flat-design subcells block and generates a BuildSimulation()
;; procedure that wires everything together.
(load "cast3c-topology.scm")

;; Load cspc's compilation infrastructure.
;; cspc.scm loads all 40+ .scm files (passes, codegen, etc.)
;; IMPORTANT: cspc defines convert-stmt, convert-expr, convert-type
;; in convert.scm.  These WILL overwrite any same-named functions.
;; That is why the adapter uses the cast3c- prefix.
(define *m3utils* (Env.Get "M3UTILS"))
(define *cspc-path* (string-append *m3utils* "/csp/src"))

;; Add cspc source directory to load path
(set! **scheme-load-path**
      (cons *cspc-path* **scheme-load-path**))

;; Load cspc core (this loads passes.scm, codegen-m3.scm, etc.)
(load (string-append *cspc-path* "/cspc.scm"))

(display "cast3c: cspc infrastructure loaded.")
(newline)


;; ===================================================================
;; 1b. S-expression node accessors
;; ===================================================================
;;
;; Accessors for structured AST nodes processed in this file.
;; sexp-tag, get-port-name, get-port-type, get-lit-value, etc.
;; are already defined by cast3c-topology.scm (loaded above).
;; This section adds accessors used only here.

;; CHP-3 port direction: (port "name" DIR type)
;; (get-port-dir p) = (caddr p) for (port name DIR type)
(define (get-port-dir p) (caddr p))

;; Type constructors with one parameter:
;;   (nat-sugar-type expr), (int-sugar-type expr),
;;   (bits-type expr), (sbits-type expr)
;; (get-type-param ty) = (cadr ty) for (tag PARAM)
(define (get-type-param ty) (cadr ty))

;; Range types: (nat-type lo hi), (int-type lo hi)
;; (get-range-type-lo ty) = (cadr ty) for (nat-type LO hi)
(define (get-range-type-lo ty) (cadr ty))
;; (get-range-type-hi ty) = (caddr ty) for (nat-type lo HI)
(define (get-range-type-hi ty) (caddr ty))

;; Named/ident/id value — generic accessor for the name:
;;   (named-type name), (ident "name"), (id sym)
;; (get-named-value node) = (cadr node) for (tag VALUE)
(define (get-named-value node) (cadr node))

;; Enum type: (enum-type val1 val2 ...)
;; (get-enum-values ty) = (cdr ty) for (enum-type V1 V2 ...)
(define (get-enum-values ty) (cdr ty))

;; Represents type: (represents-type inner encoding)
;; (get-represents-inner ty) = (cadr ty) for (represents-type INNER encoding)
(define (get-represents-inner ty) (cadr ty))
;; (get-represents-encoding ty) = (caddr ty) for (represents-type inner ENCODING)
(define (get-represents-encoding ty) (caddr ty))

;; Encoding-named: (encoding-named "name")
;; (get-encoding-name enc) = (cadr enc) for (encoding-named NAME)
(define (get-encoding-name enc) (cadr enc))

;; Encoding entries: (enc-kind entry1 entry2 ...) — list of mapping pairs
;; (get-encoding-entries enc) = (cdr enc) for (enc-kind E1 E2 ...)
(define (get-encoding-entries enc) (cdr enc))

;; Encoding pair: (sym value)
;; (get-encoding-pair-value p) = (cadr p) for (sym VALUE)
(define (get-encoding-pair-value p) (cadr p))

;; Record type: (record-type field1 field2 ...)
;; (get-record-type-items ty) = (cdr ty) for (record-type F1 F2 ...)
(define (get-record-type-items ty) (cdr ty))

;; Field node: (field name type)
;; (get-field-type-expr f) = (caddr f) for (field name TYPE)
(define (get-field-type-expr f) (caddr f))

;; Module node: (module "Name" children...)
;; (get-module-name m) = (cadr m) for (module NAME ...)
(define (get-module-name m) (cadr m))
;; (get-module-children m) = (cddr m) for (module name CHILDREN...)
(define (get-module-children m) (cddr m))

;; CHP node: (chp body)
;; (get-chp-body node) = (cadr node) for (chp BODY)
(define (get-chp-body node) (cadr node))

;; Process-type node: (process-type port1 port2 ...)
;; (get-process-type-ports node) = (cdr node) for (process-type P1 P2 ...)
(define (get-process-type-ports node) (cdr node))

;; Process info tuple from cast3c-extract-process: (name ports body)
;; (get-process-info-name info) = (car info) for (NAME ports body)
(define (get-process-info-name info) (car info))
;; (get-process-info-ports info) = (cadr info) for (name PORTS body)
(define (get-process-info-ports info) (cadr info))
;; (get-process-info-body info) = (caddr info) for (name ports BODY)
(define (get-process-info-body info) (caddr info))

;; Hash table entry name: (tag name ...) — generic for func/struct entries
;; (get-entry-name x) = (cadr x) for (tag NAME ...)
(define (get-entry-name x) (cadr x))


;; ===================================================================
;; 2. Build cspc global state from a CHP-3 flat-design process
;; ===================================================================

;; Initialize all cspc global variables to safe defaults for a CHP-3
;; process.  This replaces loaddata0!/loaddata1!/switch-proc!.

(define (cast3c-init-globals! proc-name)
  ;; Process identity
  (set! *the-prog-name* proc-name)
  (set! *the-proc-type-name* proc-name)

  ;; No FCSP functions — CHP-3 uses procedures (compiled separately)
  ;; and tasks (inlined by the adapter or future pass).
  (set! *the-funcs* '())
  (set! *the-func-tbl* (make-object-hash-table
                         (lambda (x) (if (pair? x) (get-entry-name x) ""))
                         '()))

  ;; No FCSP structs yet — CHP-3 records handled separately
  (set! *the-structs* '())
  (set! *the-struct-tbl* (make-object-hash-table
                           (lambda (x) (if (pair? x) (get-entry-name x) ""))
                           '()))

  ;; No global initialization code (CHP-3 vars are initialized inline)
  (set! *the-inits* '(sequence))
  (set! *the-initvars* '())

  ;; Clear analysis tables
  (set! *the-globals* (make-hash-table 16 atom-hash))
  (set! *the-struct-decls* '())

  ;; Stage tracking
  (set! *stage* 'init)
  'ok)


;; Build a cspc-compatible cellinfo from CHP-3 port declarations.
;;
;; cspc cellinfo format:
;;   (cellinfo "type.name" "type.name" ()
;;     ((port-definition Name dir channel-type) ...))
;;
;; CHP-3 ports are in the flat-design:
;;   (port "Name" direction type)

(define (cast3c-build-cellinfo proc-name ports)
  ;; Build cellinfo matching cspc's expected format.
  ;; Each port-def: (port-definition Name dir (channel type ...))
  ;; System ports are always appended (matching real cspc test files).
  (let* ((user-port-defs
          (map (lambda (port)
                 (let* ((name (string->symbol (get-port-name port)))
                        (dir  (case (get-port-dir port)
                                ((-) 'in)
                                ((+) 'out)
                                ((+-) 'inout)
                                (else 'in)))
                        (ty   (get-port-type port))
                        (width (cast3c-type-bit-width ty))
                        (chan-type
                         (if (eq? width 'unbounded)
                             ;; Unbounded channel: no fixed bit width
                             (list 'channel 'standard.channel.ref '(0)
                                   1 0 'f
                                   (list (list 'port-definition 'D
                                               (if (eq? dir 'in) 'out 'in)
                                               (list 'node #t 0))))
                             ;; Bounded channel
                             (list 'channel
                                   (string->symbol
                                    (string-append "standard.channel.bd("
                                                   (number->string width) ")"))
                                   1
                                   (expt 2 width)
                                   'f
                                   (list (list 'port-definition 'D
                                               (if (eq? dir 'in) 'out 'in)
                                               (list 'node #t width)))))))
                   (list 'port-definition name dir chan-type)))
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

;; Extract bit-width from a CHP-3 type expression (best effort).
;; This operates on the RAW CHP-3 type (before cast3c-convert-type),
;; since it is called from cast3c-build-cellinfo which receives the
;; original port type from the parsed S-expression.
(define (cast3c-type-bit-width ty)
  (cond
    ((not (pair? ty)) 32)
    ;; Unbounded types: no fixed width (DynamicInt at runtime)
    ((memq (sexp-tag ty) '(nat-unbounded int-unbounded)) 'unbounded)
    ((eq? (sexp-tag ty) 'nat-sugar-type)
     (if (and (pair? (get-type-param ty))
              (eq? (sexp-tag (get-type-param ty)) 'int-lit))
         (get-lit-value (get-type-param ty))
         32))
    ((eq? (sexp-tag ty) 'int-sugar-type)
     (if (and (pair? (get-type-param ty))
              (eq? (sexp-tag (get-type-param ty)) 'int-lit))
         (get-lit-value (get-type-param ty))
         32))
    ((eq? (sexp-tag ty) 'bits-type)
     (if (and (pair? (get-type-param ty))
              (eq? (sexp-tag (get-type-param ty)) 'int-lit))
         (get-lit-value (get-type-param ty))
         32))
    ((eq? (sexp-tag ty) 'sbits-type)
     (if (and (pair? (get-type-param ty))
              (eq? (sexp-tag (get-type-param ty)) 'int-lit))
         (get-lit-value (get-type-param ty))
         32))
    ((eq? (sexp-tag ty) 'bool-type) 1)
    ;; nat[lo..hi]: width from range
    ((eq? (sexp-tag ty) 'nat-type)
     (let ((lo (if (and (pair? (get-range-type-lo ty))
                        (eq? (sexp-tag (get-range-type-lo ty)) 'int-lit))
                   (get-lit-value (get-range-type-lo ty))
                   (get-range-type-lo ty)))
           (hi (if (and (pair? (get-range-type-hi ty))
                        (eq? (sexp-tag (get-range-type-hi ty)) 'int-lit))
                   (get-lit-value (get-range-type-hi ty))
                   (get-range-type-hi ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-ceiling-log2 (+ hi 1))
           32)))
    ;; int[lo..hi]: signed width from range
    ((eq? (sexp-tag ty) 'int-type)
     (let ((lo (if (and (pair? (get-range-type-lo ty))
                        (eq? (sexp-tag (get-range-type-lo ty)) 'int-lit))
                   (get-lit-value (get-range-type-lo ty))
                   (get-range-type-lo ty)))
           (hi (if (and (pair? (get-range-type-hi ty))
                        (eq? (sexp-tag (get-range-type-hi ty)) 'int-lit))
                   (get-lit-value (get-range-type-hi ty))
                   (get-range-type-hi ty))))
       (if (and (number? lo) (number? hi))
           (cast3c-signed-width lo hi)
           32)))
    ;; Named type: look up in the Phase E type-width table
    ((memq (sexp-tag ty) '(named-type id ident))
     (let* ((raw (get-named-value ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((entry (assoc name *cast3c-type-widths*)))
         (if entry (cdr entry)
             (let ((td (assoc name *cast3c-type-defs-table*)))
               (if td
                   (cast3c-type-bit-width (cdr td))
                   (error "cast3c: unresolved named type width in cast3c-type-bit-width: " ty)))))))

    ;; Enum type: width from value count
    ((eq? (sexp-tag ty) 'enum-type)
     (let ((count (length (get-enum-values ty))))
       (cast3c-ceiling-log2 count)))

    ;; Represents type: width from encoding of the underlying enum
    ((eq? (sexp-tag ty) 'represents-type)
     (let* ((inner (get-represents-inner ty))
            (encoding (get-represents-encoding ty))
            (inner-name (cond
                         ((string? inner) inner)
                         ((and (pair? inner)
                               (memq (sexp-tag inner) '(ident id named-type)))
                          (let ((n (get-named-value inner)))
                            (if (symbol? n) (symbol->string n) n)))
                         (else #f)))
            (enum-entry (if inner-name
                            (assoc inner-name *cast3c-enum-types*)
                            #f))
            ;; Extract encoding name even when enum-entry lookup fails
            (enc-name (if (and (pair? encoding)
                               (eq? (sexp-tag encoding) 'encoding-named))
                          (get-encoding-name encoding) #f)))
       (if (not enum-entry)
           ;; No named enum entry: use encoding + inline enum count
           (let ((count (if (and (pair? inner)
                                 (eq? (sexp-tag inner) 'enum-type))
                            (length (get-enum-values inner))
                            0)))
             (cond
              ((and (equal? enc-name "onehot") (> count 0)) count)
              ((and (or (equal? enc-name "ord") (equal? enc-name "gray"))
                    (> count 0))
               (cast3c-ceiling-log2 count))
              ;; Explicit encoding: find max value in encoding list
              ((and (pair? encoding)
                    (pair? (get-encoding-entries encoding))
                    (pair? (car (get-encoding-entries encoding))))
               (let ((max-val (apply max
                                (map (lambda (p)
                                       (if (and (pair? p) (pair? (cdr p))
                                                (number? (get-encoding-pair-value p)))
                                           (get-encoding-pair-value p) 0))
                                     (get-encoding-entries encoding)))))
                 (cast3c-ceiling-log2 (+ max-val 1))))
              ((pair? inner) (cast3c-type-bit-width inner))
              (else (error "cast3c: unresolved represents-type in cast3c-type-bit-width: " ty))))
           ;; Named enum entry found: use registered encoding values
           (let* ((values (cdr enum-entry))
                  (count  (length values)))
             (cond
              ((equal? enc-name "onehot") count)
              ((or (equal? enc-name "ord") (equal? enc-name "gray"))
               (cast3c-ceiling-log2 count))
              (else
               (let ((max-val (apply max (map cdr values))))
                 (cast3c-ceiling-log2 (+ max-val 1)))))))))

    ;; Record type: sum of field widths
    ((eq? (sexp-tag ty) 'record-type)
     (let ((fields (filter (lambda (f)
                             (and (pair? f) (eq? (sexp-tag f) 'field)))
                           (get-record-type-items ty))))
       (apply + (map (lambda (f) (cast3c-type-bit-width (get-field-type-expr f)))
                     fields))))

    (else 32)))


;; ===================================================================
;; 3. Extract a process from a cast3-file S-expression
;; ===================================================================

;; Given a parsed (cast3-file ...) from cast3fe, extract:
;;   - The process name
;;   - The port list
;;   - The CHP body (as a CHP-3 S-expression)
;; Then convert the body to cspc format via the adapter.

(define (cast3c-extract-process sexp)
  ;; Find module name
  (define mod-name #f)
  (define ports '())
  (define chp-body #f)

  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (sexp-tag node) 'module)
       (set! mod-name (get-module-name node))
       ;; Continue walking into module body for chp/process-type nodes
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (get-module-children node)))
      ((eq? (sexp-tag node) 'process-type)
       (set! ports (filter (lambda (p)
                             (and (pair? p) (eq? (sexp-tag p) 'port)))
                           (get-process-type-ports node))))
      ((eq? (sexp-tag node) 'chp)
       (set! chp-body (get-chp-body node)))
      (else
       (for-each (lambda (child)
                   (if (pair? child) (walk child)))
                 (cdr node)))))

  (walk sexp)

  (if (not mod-name)
      (error "cast3c: no module found in S-expression"))
  (if (not chp-body)
      (error "cast3c: no CHP body found in S-expression"))

  (list mod-name ports chp-body))


;; ===================================================================
;; 4. Main compilation flow
;; ===================================================================

(define (cast3c-compile-sexp! sexp)
  ;; sexp is a (cast3-file ...) from cast3fe

  ;; Step 0: Inline task calls (Phase D1+D2).
  ;; This rewrites the S-expression, replacing (call "task_name" args...)
  ;; with the task body (formals substituted with actuals) for every
  ;; chp-task-def in the file.  After this step, no task calls remain.
  (let ((sexp (cast3c-inline-tasks sexp)))

  ;; Step 0b: Process type definitions (Phase E).
  ;; Extract record and enum type-defs, register them in the global
  ;; tables for field layout, pack/unpack, and enum constant resolution.
  (cast3c-reset-records!)
  (cast3c-process-type-defs! sexp)

  ;; Step 1: Extract process info
  (let* ((info (cast3c-extract-process sexp))
         (proc-name (get-process-info-name info))
         (ports (get-process-info-ports info))
         (chp-body (get-process-info-body info)))

    (display (string-append "cast3c: compiling process " proc-name))
    (newline)

    ;; Step 1b: Extract and compile CHP-3 procedure declarations
    ;; (Phase C1+C2).  Procedures are non-blocking and compile to
    ;; M3 PROCEDURE declarations emitted before the process body.
    (let ((proc-code (cast3c-compile-procedures sexp)))
      (if (> (string-length proc-code) 0)
          (begin
            (display "cast3c: compiled procedure declarations")
            (newline))
          (begin
            (display "cast3c: no procedure declarations found")
            (newline)))

      ;; Step 2: Initialize cspc globals
      (cast3c-init-globals! proc-name)

      ;; Step 3: Build cellinfo
      (set! *cellinfo* (cast3c-build-cellinfo proc-name ports))

      ;; Step 4: Convert CHP body to cspc format using the adapter.
      ;; We call cast3c-convert-stmt (NOT convert-stmt, which is cspc's
      ;; M3-object-based converter loaded from convert.scm).
      (let ((cspc-body (cast3c-convert-stmt chp-body)))
        (display "cast3c: adapter conversion complete")
        (newline)

        ;; Step 5: Set up the program text (cspc's text0)
        ;; Port declarations are NOT in the text; they are in *cellinfo*.
        ;; cspc's switch-proc! only puts struct decls + process body in text.
        ;; The adapter already produces post-desugared format (var1/decl1),
        ;; so we just simplify (no desugar-stmt round-trip needed).
        (set! *the-text* (simplify-stmt cspc-body))
        (set! text0 *the-text*)

        (display "cast3c: text0 set, ready to compile")
        (newline)

        ;; Step 6: Run the 9-pass pipeline
        (display "cast3c: running compile!...")
        (newline)
        (compile!)

        (display "cast3c: compile! complete — 9 passes done")
        (newline)

        ;; Step 7: Ensure build directory exists for M3 output
        (system "mkdir -p build/src")

        ;; Step 8: Generate M3 code (process body via cspc pipeline)
        (display "cast3c: running do-m3!...")
        (newline)
        (do-m3!)

        ;; Step 9: Inject compiled procedures into the M3 module file.
        ;; Procedures are written to a separate file that the m3makefile
        ;; can include, or appended to the module.  For Phase C, we write
        ;; a companion _procs.m3 file.
        (if (> (string-length proc-code) 0)
            (let* ((root (m3-ident (string->symbol proc-name)))
                   (pfn  (string-append (build-dir) root "_procs.m3"))
                   (pwr  (FileWr.Open pfn)))
              (Wr.PutText pwr
                (string-append
                 "MODULE " root "_procs;" (string #\newline)
                 (string #\newline)
                 "IMPORT Word;" (string #\newline)
                 (string #\newline)
                 proc-code
                 (string #\newline)
                 "BEGIN END " root "_procs." (string #\newline)))
              (Wr.Close pwr)
              (display (string-append "cast3c: procedures written to " pfn))
              (newline)))

        (display (string-append "cast3c: M3 code generated for " proc-name))
        (newline)
        'ok)))))


;; Convenience: compile a .cast3 file
(define (cast3c-compile-file! filename)
  (let* ((parser-output
          (call-with-input-file filename
            (lambda (port)
              (read port))))
         ;; Actually: we need to run cast3fe externally and read its output.
         ;; For now, assume the file contains the S-expression directly.
         )
    (cast3c-compile-sexp! parser-output)))


;; Convenience: compile by name (looks for the .scm parse output)
(define (cast3c-compile! proc-name)
  (let ((filename (string-append proc-name ".sexp")))
    (display (string-append "cast3c: reading " filename))
    (newline)
    (let ((sexp (call-with-input-file filename read)))
      (cast3c-compile-sexp! sexp))))


(display "cast3c.scm loaded — CHP-3 compiler driver ready.")
(newline)
(display "  Usage: (cast3c-compile-sexp! <parsed-sexp>)")
(newline)
