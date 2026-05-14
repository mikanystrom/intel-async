;; cast3c-topology.scm — Multi-process topology extraction and
;; top-level M3 module generation (Phase F).
;;
;; Given a CHP-3 flat-design S-expression containing multiple
;; processes connected by channels (via subcells declarations),
;; extract the topology and generate a top-level Modula-3 module
;; that:
;;   1. IMPORTs all compiled process modules
;;   2. Creates channel instances
;;   3. Creates process instances via Build()
;;   4. Binds ports to channels
;;   5. Sets strap port values
;;   6. Calls Scheduler.SchedulingLoop()
;;
;; The flat-design format (from the elaborator):
;;
;;   (flat-design
;;     (process "Source" "T" (ports (port "R" + (nat-sugar-type ...)))
;;       (chp ...))
;;     (process "Buffer" "T" (ports (port "L" - ...) (port "R" + ...))
;;       (chp ...))
;;     (process "Sink" "T" (ports (port "L" - ...))
;;       (chp ...))
;;     (process "BufPipeline" "T" (ports)
;;       (subcells
;;         (chan-decl "a" (channel-type (nat-sugar-type (int-lit 8))))
;;         (chan-decl "b" (channel-type (nat-sugar-type (int-lit 8))))
;;         (instance "src" (qualified-type "Source" "T")
;;           (actuals (int-lit 8))
;;           (bindings (ident "a")))
;;         (instance "buf" (qualified-type "Buffer" "T")
;;           (actuals (int-lit 8))
;;           (bindings (ident "a") (ident "b")))
;;         (instance "sink" (qualified-type "Sink" "T")
;;           (actuals (int-lit 8))
;;           (bindings (ident "b"))))))
;;
;; The top process has a subcells block declaring channels and
;; instances; leaf processes have chp blocks.  Bindings are
;; positional: the i-th binding in the instance corresponds to
;; the i-th port in the process type.
;;
;; April 15, 2026 -- Agent D

;; ===================================================================
;; 0. Portability: filter may not be in every mscheme environment
;; ===================================================================

;; Redefine filter if not already present (harmless when cspc or
;; the elaborator has already defined it).
(define (cast3c-topo-filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst))
         (cons (car lst) (cast3c-topo-filter pred (cdr lst))))
        (else (cast3c-topo-filter pred (cdr lst)))))

;; ===================================================================
;; 1. Topology data model
;; ===================================================================

;; A topology record:
;;   (topology system-name channels instances strap-map)
;;
;; channel:  (topo-channel name width slack cspc-type)
;; instance: (topo-instance name proc-type-name port-bindings)
;; port-binding: (topo-binding port-name channel-name)
;; strap:    (topo-strap inst-name port-name value)

(define (make-topology name channels instances straps)
  (list 'topology name channels instances straps))

(define (topo-name t)       (cadr t))
(define (topo-channels t)   (caddr t))
(define (topo-instances t)  (cadddr t))

;; Default slack = 1.  The pipeline requires buffered channels for
;; deadlock-free operation: Writeback sends initial tokens before
;; the loop, and the slack-1 buffer allows pipeline bootstrap.
;; The one-cycle feedback offset is handled by Fetch's delay-slot
;; logic (branch_pending defers the jump by one cycle).
(define *cast3c-default-slack* 1)
(define (topo-straps t)     (car (cddddr t)))

(define (make-topo-channel name width slack cspc-type)
  (list 'topo-channel name width slack cspc-type))

(define (tchan-name ch)      (cadr ch))
(define (tchan-width ch)     (caddr ch))
(define (tchan-slack ch)     (cadddr ch))
(define (tchan-cspc-type ch) (car (cddddr ch)))

(define (make-topo-instance name proc-type bindings)
  (list 'topo-instance name proc-type bindings))

(define (tinst-name inst)      (cadr inst))
(define (tinst-proc-type inst) (caddr inst))
(define (tinst-bindings inst)  (cadddr inst))

(define (make-topo-binding port-name channel-name)
  (list 'topo-binding port-name channel-name))

(define (tbind-port tb)    (cadr tb))
(define (tbind-channel tb) (caddr tb))

(define (make-topo-strap inst-name port-name value)
  (list 'topo-strap inst-name port-name value))

(define (tstrap-inst ts)  (cadr ts))
(define (tstrap-port ts)  (caddr ts))
(define (tstrap-value ts) (cadddr ts))

;; ===================================================================
;; 1b. S-expression node accessors
;; ===================================================================
;;
;; Accessors for the structured AST node types processed in this
;; file.  These replace bare car/cdr on known node types, per
;; coding-practices.tex.

;; Generic tag accessor for any tagged S-expression node.
;; (sexp-tag '(foo bar baz)) = (car '(foo bar baz)) = 'foo
(define (sexp-tag node) (car node))

;; flat-design node: (flat-design item1 item2 ...)
;; (get-design-items d) = (cdr d) for (flat-design ITEM1 ITEM2 ...)
(define (get-design-items d) (cdr d))

;; process node: (process "ModName" "TypeName" (ports ...) block1 ...)
;; (get-process-mod-name p) = (cadr p) for (process MODNAME ...)
(define (get-process-mod-name p) (cadr p))
;; (get-process-type-name p) = (caddr p) for (process mod TYPENAME ...)
(define (get-process-type-name p) (caddr p))
;; (get-process-ports-node p) = (cadddr p) for (process mod type PORTS ...)
(define (get-process-ports-node p) (cadddr p))
;; (get-process-blocks p) — blocks following the ports node
(define (get-process-blocks p)
  (if (> (length p) 4) (cdr (cdddr p)) '()))

;; port node: (port name dir type) — name is symbol (parser) or string (elaborator)
(define (get-port-name p)
  (let ((n (cadr p)))
    (if (symbol? n) (symbol->string n) n)))
;; (get-port-type p) = (cadddr p) for (port name dir TYPE)
(define (get-port-type p) (cadddr p))

;; ports container: (ports port1 port2 ...)
;; (get-ports-items pn) = (cdr pn) for (ports P1 P2 ...)
(define (get-ports-items pn) (cdr pn))

;; chan-decl node: (chan-decl name chan-type-expr [(slack expr)])
;; name is symbol (parser) or string (after elaboration via sexp-name)
(define (get-chan-decl-name cd)
  (let ((n (cadr cd)))
    (if (symbol? n) (symbol->string n) n)))
;; (get-chan-decl-type cd) = (caddr cd) for (chan-decl name TYPE ...)
(define (get-chan-decl-type cd) (caddr cd))
;; (get-chan-decl-rest cd) = (cdddr cd) for slack clause
(define (get-chan-decl-rest cd) (cdddr cd))

;; instance / new-instance node: (instance name type-expr children...)
;; name is symbol (parser) or string (after elaboration via sexp-name)
(define (get-instance-name i)
  (let ((n (cadr i)))
    (if (symbol? n) (symbol->string n) n)))
;; (get-instance-type-expr i) = (caddr i) for (instance name TYPE ...)
(define (get-instance-type-expr i) (caddr i))

;; subcells node: (subcells item1 item2 ...)
;; (get-subcells-items sc) = (cdr sc) for (subcells I1 I2 ...)
(define (get-subcells-items sc) (cdr sc))

;; bindings node: (bindings expr1 expr2 ...)
;; (get-bindings-exprs b) = (cdr b) for (bindings E1 E2 ...)
(define (get-bindings-exprs b) (cdr b))

;; actuals node: (actuals expr1 expr2 ...)
;; (get-actuals-exprs a) = (cdr a) for (actuals E1 E2 ...)
(define (get-actuals-exprs a) (cdr a))

;; topology S-expr node (not the topology record):
;;   (topology "Name" items...)
;; (get-topo-node-name tn) = (cadr tn) for (topology NAME ...)
(define (get-topo-node-name tn) (cadr tn))
;; (get-topo-node-items tn) = (cddr tn) for (topology name ITEMS...)
(define (get-topo-node-items tn) (cddr tn))

;; channel-type node: (channel-type inner-type)
;; (get-channel-type-inner ct) = (cadr ct) for (channel-type INNER)
(define (get-channel-type-inner ct) (cadr ct))

;; Literal value nodes: bare numbers now; legacy (int-lit N) accepted.
;; (get-lit-value node) = (cadr node) for legacy (int-lit VALUE)
(define (get-lit-value node) (cadr node))

;; ident node: legacy (ident "name") — now superseded by (id sym)
;; (get-ident-name node) = (cadr node) for (ident NAME)
(define (get-ident-name node) (cadr node))

;; id node: (id sym)
;; (get-id-name node) = (cadr node) for (id NAME)
(define (get-id-name node) (cadr node))

;; qualified node: (qualified "a" "b")
;; (get-qualified-first q) = (cadr q) for (qualified FIRST second)
(define (get-qualified-first q) (cadr q))
;; (get-qualified-second q) = (caddr q) for (qualified first SECOND)
(define (get-qualified-second q) (caddr q))

;; qualified-type node: (qualified-type "Module" "Type")
;; (get-qualified-type-module qt) = (cadr qt) for (qualified-type MODULE type)
(define (get-qualified-type-module qt) (cadr qt))

;; named-type node: (named-type "Name")
;; (get-named-type-name nt) = (cadr nt) for (named-type NAME)
(define (get-named-type-name nt) (cadr nt))

;; field-access node: (field-access base "field")
;; (get-field-access-base fa) = (cadr fa) for (field-access BASE field)
(define (get-field-access-base fa) (cadr fa))

;; member-access node: (member-access base field)
;; (get-member-access-base ma) = (cadr ma) for (member-access BASE field)
(define (get-member-access-base ma) (cadr ma))
;; (get-member-access-field ma) = (caddr ma) for (member-access base FIELD)
(define (get-member-access-field ma) (caddr ma))

;; instantiated-type node: (instantiated-type type-expr (actuals ...))
;; (get-instantiated-type-base it) = (cadr it) for (instantiated-type BASE actuals)
(define (get-instantiated-type-base it) (cadr it))

;; source-intf node: (source-intf "Name")
;; (get-source-intf-name si) = (cadr si) for (source-intf NAME)
(define (get-source-intf-name si) (cadr si))

;; slack node: (slack expr)
;; (get-slack-expr s) = (cadr s) for (slack EXPR)
(define (get-slack-expr s) (cadr s))

;; Type node accessors — needed for structural type comparison.
;; These may also be defined in cast3c.scm but must be available here
;; since cast3c-topology.scm can be loaded independently via setup.scm.

;; Type constructors with one parameter:
;;   (nat-sugar-type expr), (bits-type expr), etc.
;; (get-type-param ty) = (cadr ty) for (tag PARAM)
(define (get-type-param ty) (cadr ty))

;; Range types: (nat-type lo hi), (int-type lo hi)
(define (get-range-type-lo ty) (cadr ty))
(define (get-range-type-hi ty) (caddr ty))

;; Named/ident/id value: (named-type name), (ident "name"), (id sym)
(define (get-named-value node) (cadr node))

;; Record type: (record-type field1 field2 ...)
;; (get-record-type-items ty) = (cdr ty) for (record-type F1 F2 ...)
(define (get-record-type-items ty) (cdr ty))

;; Field node: (field name type)
;; (get-field-type-expr f) = (caddr f) for (field name TYPE)
(define (get-field-type-expr f) (caddr f))

;; Enum type: (enum-type val1 val2 ...)
;; (get-enum-values ty) = (cdr ty) for (enum-type V1 V2 ...)
(define (get-enum-values ty) (cdr ty))

;; Represents type: (represents-type inner encoding)
(define (get-represents-inner ty) (cadr ty))
(define (get-represents-encoding ty) (caddr ty))

;; ===================================================================
;; 1c. Structural type comparison for port type checking
;; ===================================================================
;;
;; Implements the structural identity rule from the LRM (Section 5.2):
;;   - Integer types: same signedness and width
;;   - Bool: bool = bool
;;   - Enum: same member names in same order
;;   - Record: same field names, same field types (recursive), same order
;;   - Array: same index range and identical element type
;;   - Set: same base enum type
;;   - Represents: same base enum type and same encoding
;;   - Named types: expand alias and compare underlying type
;;
;; Input: raw CHP-3 type S-expressions as emitted by the elaborator.
;; Uses *cast3c-type-defs-table* for named type expansion.

;; Field name accessor: (field "name" type)
;; (get-field-name-str f) = (cadr f) for (field NAME type)
(define (get-field-name-str f) (cadr f))

;; Resolve a type parameter that may be a bare number or (int-lit N).
;; Returns a number, or the original value if not resolvable.
(define (cast3c-resolve-type-param p)
  (cond
    ((number? p) p)
    ((and (pair? p) (eq? (sexp-tag p) 'int-lit)) (get-lit-value p))
    (else p)))

;; Expand named types to their underlying definition.
;; Uses the symtab (scope 0 = root/global) with fallback to
;; *cast3c-type-defs-table* for types not yet in the symtab.
;; Returns the type unchanged if it is not a named reference.
(define (cast3c-expand-named-type ty)
  (cond
    ((not (pair? ty)) ty)
    ((memq (sexp-tag ty) '(named-type id ident))
     (let* ((raw (get-named-value ty))
            (name (if (string? raw) (string->symbol raw) raw))
            ;; Try symtab first (scope 0 = global)
            (st (symtab-source-type name 0))
            (resolved (or st
                          (let ((td (assoc name *cast3c-type-defs-table*)))
                            (and td (cdr td))))))
       (if resolved
           (cast3c-expand-named-type resolved)
           ty)))
    ((eq? (sexp-tag ty) 'qualified-type)
     ;; Try symtab qualified lookup first
     (let* ((mod-name (cadr ty))
            (type-name (caddr ty))
            (mod-sym (if (symbol? mod-name) mod-name (string->symbol mod-name)))
            (type-sym (if (symbol? type-name) type-name (string->symbol type-name)))
            (st (symtab-lookup-qualified mod-sym type-sym 0)))
       (if (and st (eq? (cadr st) 'type-def))
           (let ((src (symtab-binding-slot st 'source)))
             (if src
                 (cast3c-expand-named-type (cadr src))
                 ty))
           ;; Fall back to flat registry
           (let* ((qname (string->symbol
                          (string-append (symbol->string mod-sym)
                                         "." (symbol->string type-sym))))
                  (td (assoc qname *cast3c-type-defs-table*)))
             (if td
                 (cast3c-expand-named-type (cdr td))
                 (let ((td2 (assoc type-sym *cast3c-type-defs-table*)))
                   (if td2
                       (cast3c-expand-named-type (cdr td2))
                       ty)))))))
    (else ty)))

;; Normalize a type to its canonical structural form for comparison.
;; Returns a canonical S-expression suitable for equal? comparison.
;;
;; Handles BOTH the raw parser format (bits-type, nat-sugar-type, etc.)
;; AND the elaborator's internal format (integer, boolean, etc.).
;;
;; Normalization rules (from LRM Section 5.2):
;;   - Integer types: same signedness and width → (integer SIGNED? WIDTH)
;;   - Bool: (boolean) regardless of const flag
;;   - Named/qualified types: expand alias and compare underlying type
;;   - Compound types: normalize recursively
(define (cast3c-normalize-type ty)
  (let ((ty (cast3c-expand-named-type ty)))
    (cond
      ((not (pair? ty)) ty)

      ;; --- Elaborator internal format ---
      ;; Boolean: (boolean CONST?) → (boolean)
      ((eq? (sexp-tag ty) 'boolean)
       '(boolean))

      ;; Integer: (integer CONST? SIGNED? WIDTH RANGES)
      ;; Normalize to (integer SIGNED? WIDTH), dropping const and ranges.
      ;; Width of () means unbounded.
      ((eq? (sexp-tag ty) 'integer)
       (let ((signed? (caddr ty))
             (width   (cadddr ty)))
         (if (or (null? width) (eq? width '()))
             ;; Unbounded
             (list 'integer signed? 'unbounded)
             (list 'integer signed? width))))

      ;; --- Raw parser format ---
      ;; Bool
      ((eq? (sexp-tag ty) 'bool-type)
       '(boolean))

      ;; Nil (synchronization-only channel)
      ((eq? (sexp-tag ty) 'nil-type) '(nil-type))

      ;; Unbounded types
      ((eq? (sexp-tag ty) 'nat-unbounded)
       (list 'integer #f 'unbounded))
      ((eq? (sexp-tag ty) 'int-unbounded)
       (list 'integer #t 'unbounded))

      ;; Unsigned fixed-width: bits[N], nat[N]
      ((memq (sexp-tag ty) '(bits-type nat-sugar-type))
       (let ((w (cast3c-resolve-type-param (get-type-param ty))))
         (list 'integer #f w)))

      ;; Signed fixed-width: sbits[N], int[N]
      ((memq (sexp-tag ty) '(sbits-type int-sugar-type))
       (let ((w (cast3c-resolve-type-param (get-type-param ty))))
         (list 'integer #t w)))

      ;; Unsigned range: nat[lo..hi]
      ((eq? (sexp-tag ty) 'nat-type)
       (let ((lo (cast3c-resolve-type-param (get-range-type-lo ty)))
             (hi (cast3c-resolve-type-param (get-range-type-hi ty))))
         (if (and (number? lo) (number? hi))
             (list 'integer #f (cast3c-ceiling-log2 (+ hi 1)))
             ty)))

      ;; Signed range: int[lo..hi]
      ((eq? (sexp-tag ty) 'int-type)
       (let ((lo (cast3c-resolve-type-param (get-range-type-lo ty)))
             (hi (cast3c-resolve-type-param (get-range-type-hi ty))))
         (if (and (number? lo) (number? hi))
             (list 'integer #t (cast3c-signed-width lo hi))
             ty)))

      ;; Enum: values are part of the identity
      ((eq? (sexp-tag ty) 'enum-type)
       (cons 'enum-type (get-enum-values ty)))

      ;; Record: normalize each field type recursively
      ((eq? (sexp-tag ty) 'record-type)
       (cons 'record-type
             (map (lambda (f)
                    (list 'field
                          (get-field-name-str f)
                          (cast3c-normalize-type (get-field-type-expr f))))
                  (get-record-type-items ty))))

      ;; Set: normalize base type
      ((eq? (sexp-tag ty) 'set-type)
       (list 'set-type (cast3c-normalize-type (cadr ty))))

      ;; Array: normalize element type, resolve bounds
      ;; Old format: (array-type lo hi elem-type) — 4 elements
      ;; New format: (array-type index-type elem-type) — 3 elements
      ((eq? (sexp-tag ty) 'array-type)
       (if (= (length ty) 4)
           ;; Old format: (array-type lo hi elem)
           (list 'array-type
                 (cast3c-resolve-type-param (cadr ty))
                 (cast3c-resolve-type-param (caddr ty))
                 (cast3c-normalize-type (cadddr ty)))
           ;; New format: (array-type index-type elem)
           (list 'array-type
                 (cast3c-normalize-type (cadr ty))
                 (cast3c-normalize-type (caddr ty)))))

      ;; Represents: normalize base type, preserve encoding
      ((eq? (sexp-tag ty) 'represents-type)
       (list 'represents-type
             (cast3c-normalize-type (get-represents-inner ty))
             (get-represents-encoding ty)))

      ;; Channel type (in case port type wraps one)
      ((eq? (sexp-tag ty) 'channel-type)
       (list 'channel-type
             (cast3c-normalize-type (get-channel-type-inner ty))))

      ;; Fallback: return as-is
      (else ty))))

;; Two types are structurally identical if their normalized forms are equal.
(define (types-structurally-identical? t1 t2)
  (equal? (cast3c-normalize-type t1) (cast3c-normalize-type t2)))

;; Format a type S-expression as a human-readable string for error messages.
;; Handles both raw parser format and elaborator internal format.
(define (cast3c-type-to-string ty)
  (cond
    ((not (pair? ty)) (stringify ty))
    ;; Elaborator format: (boolean CONST?)
    ((eq? (sexp-tag ty) 'boolean) "bool")
    ;; Elaborator format: (integer CONST? SIGNED? WIDTH RANGES)
    ((eq? (sexp-tag ty) 'integer)
     (let ((signed? (caddr ty))
           (width   (cadddr ty)))
       (cond
         ((or (null? width) (eq? width '()))
          (if signed? "int" "nat"))
         (signed?
          (string-append "sbits[" (number->string width) "]"))
         (else
          (string-append "bits[" (number->string width) "]")))))
    ;; Raw parser format
    ((eq? (sexp-tag ty) 'bool-type) "bool")
    ((eq? (sexp-tag ty) 'nil-type)  "nil")
    ((eq? (sexp-tag ty) 'nat-unbounded) "nat")
    ((eq? (sexp-tag ty) 'int-unbounded) "int")
    ((eq? (sexp-tag ty) 'bits-type)
     (string-append "bits[" (stringify (cast3c-resolve-type-param (get-type-param ty))) "]"))
    ((eq? (sexp-tag ty) 'sbits-type)
     (string-append "sbits[" (stringify (cast3c-resolve-type-param (get-type-param ty))) "]"))
    ((eq? (sexp-tag ty) 'nat-sugar-type)
     (string-append "nat[" (stringify (cast3c-resolve-type-param (get-type-param ty))) "]"))
    ((eq? (sexp-tag ty) 'int-sugar-type)
     (string-append "int[" (stringify (cast3c-resolve-type-param (get-type-param ty))) "]"))
    ((eq? (sexp-tag ty) 'nat-type)
     (string-append "nat["
       (stringify (cast3c-resolve-type-param (get-range-type-lo ty)))
       ".."
       (stringify (cast3c-resolve-type-param (get-range-type-hi ty)))
       "]"))
    ((eq? (sexp-tag ty) 'int-type)
     (string-append "int["
       (stringify (cast3c-resolve-type-param (get-range-type-lo ty)))
       ".."
       (stringify (cast3c-resolve-type-param (get-range-type-hi ty)))
       "]"))
    ((eq? (sexp-tag ty) 'enum-type)
     (string-append "enum{" (stringify (get-enum-values ty)) "}"))
    ((eq? (sexp-tag ty) 'record-type) "record{...}")
    ((eq? (sexp-tag ty) 'named-type) (stringify (get-named-value ty)))
    ((eq? (sexp-tag ty) 'qualified-type)
     (string-append (stringify (cadr ty)) "." (stringify (caddr ty))))
    (else (stringify ty))))

;; Check that all ports connected to each channel have identical types.
;;
;; topology: topology record (from cast3c-extract-topology)
;; design:   (flat-design ...) S-expression
;;
;; For each channel in the topology, collects the port types from all
;; instances that bind to it, then verifies they are structurally
;; identical.  Calls (error ...) on mismatch.
(define (cast3c-check-channel-types! topology design)
  ;; Build a map: channel-name → list of (inst-name port-name port-type)
  (let ((chan-port-map '()))

    (for-each
     (lambda (inst)
       (let* ((iname (tinst-name inst))
              (ptype (tinst-proc-type inst))
              (proc-def (cast3c-find-process-by-name design ptype))
              (ports (if proc-def (cast3c-get-ports proc-def) '()))
              (bindings (tinst-bindings inst)))
         (for-each
          (lambda (b)
            (let* ((port-name (tbind-port b))
                   (chan-name (tbind-channel b))
                   ;; Find the port definition to get its type
                   (port-entry
                    (let ploop ((ps ports))
                      (cond
                        ((null? ps) #f)
                        ((equal? (get-port-name (car ps)) port-name)
                         (car ps))
                        (else (ploop (cdr ps)))))))
              (if port-entry
                  (let* ((pty (get-port-type port-entry))
                         (existing (assoc chan-name chan-port-map))
                         (entry (list iname port-name pty)))
                    (if existing
                        ;; Append to existing list
                        (set-cdr! existing
                                  (cons entry (cdr existing)))
                        ;; New channel entry
                        (set! chan-port-map
                              (cons (cons chan-name (list entry))
                                    chan-port-map)))))))
          bindings)))
     (topo-instances topology))

    ;; Check each channel: all port types must be structurally identical
    (for-each
     (lambda (entry)
       (let ((chan-name (car entry))
             (port-infos (cdr entry)))
         (if (>= (length port-infos) 2)
             ;; Compare all port types against the first
             (let* ((first-info (car port-infos))
                    (first-type (caddr first-info))
                    (first-inst (car first-info))
                    (first-port (cadr first-info)))
               (for-each
                (lambda (other-info)
                  (let ((other-type (caddr other-info))
                        (other-inst (car other-info))
                        (other-port (cadr other-info)))
                    (if (not (types-structurally-identical? first-type other-type))
                        (error (string-append
                                "port type mismatch on channel '" chan-name
                                "': " first-inst "." first-port
                                " : " (cast3c-type-to-string first-type)
                                ", " other-inst "." other-port
                                " : " (cast3c-type-to-string other-type))))))
                (cdr port-infos))))))
     chan-port-map)))


;; ===================================================================
;; 2. Extract topology from a flat-design S-expression
;; ===================================================================

;; Find the top-level process (the one with a subcells block).
(define (cast3c-find-top-process design)
  (let loop ((items (get-design-items design)))
    (cond
      ((null? items) #f)
      ((and (pair? (car items))
            (eq? (sexp-tag (car items)) 'process))
       (let ((proc (car items)))
         ;; Check if this process has a subcells block
         (let check ((blocks (get-process-blocks proc)))
           (cond
             ((null? blocks) (loop (cdr items)))
             ((and (pair? (car blocks))
                   (eq? (sexp-tag (car blocks)) 'subcells))
              proc)
             (else (check (cdr blocks)))))))
      (else (loop (cdr items))))))

;; Find a standalone (topology "Name" ...) node in the flat-design.
;; The elaborator emits this when expanding subcells into separate
;; process entries — the topology node preserves the wiring info.
(define (cast3c-find-topology-node design)
  (let loop ((items (get-design-items design)))
    (cond
      ((null? items) #f)
      ((and (pair? (car items))
            (eq? (sexp-tag (car items)) 'topology))
       (car items))
      (else (loop (cdr items))))))

;; Find a leaf process by module name or type name in the flat-design.
;; Tries module name first (exact match on cadr), then type name (caddr).
;; Find a process definition by name in the design.
;; Uses string comparison on the tag to avoid symbol interning
;; issues between compiled and interpreted modules.
(define (cast3c-find-process-by-name design name)
  (define (process-node? item)
    (and (pair? item) (> (length item) 4)
         (symbol? (sexp-tag item))
         (string=? (symbol->string (sexp-tag item)) "process")))
  ;; First pass: match by module name (cadr)
  (let loop ((items (get-design-items design)))
    (cond
      ((null? items)
       ;; Second pass: match by type name (caddr)
       (let loop2 ((items (get-design-items design)))
         (cond
           ((null? items) #f)
           ((and (process-node? (car items))
                 (equal? (get-process-type-name (car items)) name))
            (car items))
           (else (loop2 (cdr items))))))
      ((and (process-node? (car items))
            (equal? (get-process-mod-name (car items)) name))
       (car items))
      (else (loop (cdr items))))))

;; Extract the subcells block from a process.
(define (cast3c-get-subcells proc)
  (let loop ((blocks (get-process-blocks proc)))
    (cond
      ((null? blocks) #f)
      ((and (pair? (car blocks)) (eq? (sexp-tag (car blocks)) 'subcells))
       (car blocks))
      (else (loop (cdr blocks))))))

;; Extract the ports list from a process.
;; Process: (process "Name" "TypeName" (ports (port ...) ...) ...)
(define (cast3c-get-ports proc)
  (let ((ports-node (get-process-ports-node proc)))
    (if (and (pair? ports-node) (eq? (sexp-tag ports-node) 'ports))
        (cast3c-topo-filter (lambda (p) (and (pair? p) (eq? (sexp-tag p) 'port)))
                (get-ports-items ports-node))
        '())))

;; Extract port names in order from a process.
;; Port arrays are returned as a single name (the array port name),
;; matching the single port-definition entry in cellinfo.
(define (cast3c-get-port-names proc)
  (map (lambda (port) (get-port-name port))
       (cast3c-get-ports proc)))

;; Extract port names from a parsed (cast3-file ...) S-expression.
;; Looks for (interface "Name" ... (type-opaque "T" (process-type (port ...))))
;; and extracts port names from the process-type's port list.
(define (cast3c-get-port-names-from-parsed sexp)
  (define ports '())
  (define (find-ports node)
    (cond
      ((not (pair? node)) #f)
      ((and (eq? (sexp-tag node) 'port) (string? (get-port-name node)))
       (set! ports (cons (get-port-name node) ports)))
      ((eq? (sexp-tag node) 'process-type)
       (for-each find-ports (cdr node)))
      ((eq? (sexp-tag node) 'type-opaque)
       (for-each find-ports (cdr node)))
      ((memq (sexp-tag node) '(interface module cast3-file))
       (for-each find-ports (cdr node)))
      (else #f)))
  (find-ports sexp)
  (reverse ports))

;; Get the channel data width from a channel-type expression.
;; (channel-type (nat-sugar-type (int-lit 8))) -> 8
;; (channel-type (bits-type (int-lit 32))) -> 32
(define (cast3c-channel-type-width chan-type)
  ;; Returns width as integer, 'bool for boolean, or (record <name> <bits>)
  ;; for record-typed channel types.
  (if (and (pair? chan-type) (eq? (sexp-tag chan-type) 'channel-type))
      (let ((inner (get-channel-type-inner chan-type)))
        (cond ((and (chp3-mode?)
                    (pair? inner)
                    (eq? (car inner) 'boolean))
               'bool)
              ;; Record-typed channel
              ((and (chp3-mode?)
                    (pair? inner)
                    (eq? (car inner) 'record-type))
               (let* ((rec-name (cast3c-record-type-name inner))
                      (total-bits (cast3c-type-bit-width inner)))
                 (list 'record rec-name total-bits)))
              (else (cast3c-type-bit-width inner))))
      (error "cast3c-channel-type-width: not a channel-type expression" chan-type)))

;; Convert the inner type of a channel-type to cspc format.
;; Returns the cspc type expression (integer ...), (boolean ...), (structure ...), etc.
;; If chan-type is not a well-formed channel-type, returns #f.
(define (cast3c-channel-cspc-type chan-type)
  (if (and (pair? chan-type) (eq? (sexp-tag chan-type) 'channel-type))
      (let ((inner (get-channel-type-inner chan-type)))
        (convert-type-to-csp inner))
      #f))

;; Extract an integer slack value from a constant expression.  The
;; elaborator is expected to have already reduced it to (int-lit N)
;; by evaluating any parameter references.  We still accept a bare
;; int-lit or a raw number to be robust against unelaborated input.
(define (cast3c-extract-slack-value expr)
  (cond
    ((number? expr) expr)
    (else (error (string-append "cast3c-topology: slack is not a constant; "
                                "elaborator must reduce it first")))))

;; Extract the process-type module name from a type expression.
;; (qualified-type "Source" "T") -> "Source"
;; (named-type "Buffer") -> "Buffer"
;; (process-type ...) -> #f (caller must use source-intf)
(define (cast3c-instance-proc-name type-expr)
  (cond
    ((and (pair? type-expr) (eq? (sexp-tag type-expr) 'qualified-type))
     (get-qualified-type-module type-expr))
    ((and (pair? type-expr) (eq? (sexp-tag type-expr) 'named-type))
     (get-named-type-name type-expr))
    ((and (pair? type-expr) (eq? (sexp-tag type-expr) 'process-type))
     #f)  ;; inline process-type — caller uses source-intf
    ;; Old format: (field-access (id Fetch) "T")
    ((and (pair? type-expr) (eq? (sexp-tag type-expr) 'field-access))
     (let ((base (get-field-access-base type-expr)))
       (if (and (pair? base) (eq? (sexp-tag base) 'id))
           (let ((n (get-id-name base)))
             (symbol->string n))
           (stringify base))))
    ;; New format: (member-access (id Fetch) T)
    ((and (pair? type-expr) (eq? (sexp-tag type-expr) 'member-access))
     (let ((base (get-member-access-base type-expr)))
       (if (and (pair? base) (eq? (sexp-tag base) 'id))
           (let ((n (get-id-name base)))
             (symbol->string n))
           (stringify base))))
    ;; (instantiated-type type-expr (actuals ...))
    ((and (pair? type-expr) (eq? (sexp-tag type-expr) 'instantiated-type))
     (cast3c-instance-proc-name (get-instantiated-type-base type-expr)))
    ;; (id sym) — bare identifier reference
    ((and (pair? type-expr) (eq? (sexp-tag type-expr) 'id))
     (let ((n (get-id-name type-expr)))
       (symbol->string n)))
    ((string? type-expr) type-expr)
    (else (error (string-append "cast3c-topology: cannot extract process name from: "
                                (stringify type-expr))))))

;; Extract source-intf name from an instance node's children.
;; (instance "name" type (actuals ...) (bindings ...) (source-intf "Fetch"))
(define (cast3c-instance-source-intf item)
  (let loop ((rest (cdr item)))
    (cond
      ((null? rest) #f)
      ((and (pair? (car rest))
            (eq? (sexp-tag (car rest)) 'source-intf))
       (get-source-intf-name (car rest)))
      (else (loop (cdr rest))))))

;; Resolve the binding expression to a channel name.
;; (ident "a") -> "a"
;; (int-lit N) -> strap (returns #f, handled by caller)
(define (cast3c-resolve-binding expr)
  (cond
    ((and (pair? expr) (eq? (sexp-tag expr) 'id))
     (let ((n (get-id-name expr)))
       (symbol->string n)))
    ((and (pair? expr) (eq? (sexp-tag expr) 'qualified))
     (string-append (get-qualified-first expr) "." (get-qualified-second expr)))
    ((and (pair? expr) (eq? (sexp-tag expr) 'member-access))
     (let ((base (get-member-access-base expr))
           (field (get-member-access-field expr)))
       (string-append (if (and (pair? base) (eq? (sexp-tag base) 'id))
                          (let ((n (get-id-name base)))
                            (symbol->string n))
                          (stringify base))
                      "."
                      (if (symbol? field) (symbol->string field) field))))
    (else #f)))  ;; literal value = strap

;; Extract a literal value for strap ports.
(define (cast3c-resolve-strap-value expr)
  (cond
    ((number? expr) expr)
    ((boolean? expr) expr)
    ((and (pair? expr) (eq? (sexp-tag expr) 'bool-lit))
     (if (eq? (get-lit-value expr) 'true) #t #f))
    (else #f)))

;; Find a .cast3 source file by process name in the search path.
;; Returns the full path or #f.
(define (find-source-file proc-name)
  (let ((filename (string-append proc-name ".cast3")))
    (let try-dir ((dirs *elab-search-path*))
      (if (null? dirs)
          #f
          (let ((path (string-append (car dirs) "/" filename)))
            (if (= 0 (system (string-append "test -f '" path "'")))
                path
                (try-dir (cdr dirs))))))))

;; Main topology extraction.
;; design: (flat-design (process ...) (process ...) ...)
;; Returns a topology record.
;;
;; Handles two formats:
;;   1. A process with (subcells ...) — e.g. from run-all-mips.sh
;;   2. A standalone (topology "Name" ...) node — from the elaborator
;;      when it expands subcells into separate process entries.
(define (cast3c-extract-topology design)
  (let* ((top (cast3c-find-top-process design))
         (topo-node (if top #f (cast3c-find-topology-node design))))
    (if (and (not top) (not topo-node))
        (error "cast3c-topology: no subcells process or topology node found"))
    (let* ((top-name (if top (get-process-mod-name top)
                         (get-topo-node-name topo-node)))
           (items (cond
                    (top (let ((sc (cast3c-get-subcells top)))
                           (if sc (get-subcells-items sc) '())))
                    (topo-node (get-topo-node-items topo-node))
                    (else '())))
           (channels '())
           (instances '())
           (straps '()))

      ;; Walk subcells items
      (for-each
       (lambda (item)
         (cond
           ;; Channel declaration:
           ;;   (chan-decl "name" (channel-type ...))
           ;;   (chan-decl "name" (channel-type ...) (slack expr))
           ;; Slack follows FCSP semantics: Σ >= 0 is the max unconsumed
           ;; messages.  Σ = 0 is slack-zero (synchronous).  Default is 1
           ;; when omitted, matching cspc's cspbuild.scm.
           ((and (pair? item) (eq? (sexp-tag item) 'chan-decl))
            (let* ((name (get-chan-decl-name item))
                   (ctype (get-chan-decl-type item))
                   (is-chan (and (pair? ctype)
                                (eq? (sexp-tag ctype) 'channel-type)))
                   (width (if is-chan
                              (cast3c-channel-type-width ctype)
                              #f))  ;; type missing — resolve from port types later
                   (cspc-ty (if is-chan
                                (cast3c-channel-cspc-type ctype)
                                #f))
                   (slack-clause (if is-chan
                                    (get-chan-decl-rest item)
                                    ;; no type: (chan-decl name (slack N))
                                    (cddr item)))
                   (slack (if (and (not (null? slack-clause))
                                   (pair? (car slack-clause))
                                   (eq? (sexp-tag (car slack-clause)) 'slack))
                              (cast3c-extract-slack-value
                               (get-slack-expr (car slack-clause)))
                              *cast3c-default-slack*)))
              (if (< slack 0)
                  (error (string-append "chan-decl '" name "': slack must be non-negative, got "
                                        (number->string slack))))
              (set! channels
                    (cons (make-topo-channel name width slack cspc-ty) channels))))

           ;; Instance: (instance "name" type-expr (actuals ...) (bindings ...))
           ;; Also: (new-instance "name" type-expr (bindings ...))
           ((and (pair? item) (or (eq? (sexp-tag item) 'instance)
                                  (eq? (sexp-tag item) 'new-instance)))
            (let* ((inst-name (get-instance-name item))
                   (type-expr (get-instance-type-expr item))
                   (proc-name-raw (cast3c-instance-proc-name type-expr))
                   ;; If type-expr is (process-type ...), fall back to
                   ;; (source-intf "Name") tag placed by the elaborator
                   (proc-name (or proc-name-raw
                                  (cast3c-instance-source-intf item)
                                  (error (string-append
                                          "cast3c-topology: instance '"
                                          inst-name
                                          "' has inline process-type but no source-intf"))))
                   ;; Find the process definition to get port names.
                   ;; First try the flat design; if not found (separate
                   ;; compilation), fall back to the parsed source cache.
                   (proc-def (cast3c-find-process-by-name design proc-name))
                   (port-names
                    (cond
                      (proc-def (cast3c-get-port-names proc-def))
                      ;; Fallback: re-parse the source file to get port names
                      (else
                       (let ((path (find-source-file proc-name)))
                         (if path
                             (let ((fresh (parse-cast3-file path)))
                               (if fresh
                                   (cast3c-get-port-names-from-parsed fresh)
                                   '()))
                             '())))))
                   ;; Get the bindings clause
                   ;; For (instance): look for (bindings ...) in children,
                   ;;   OR extract actuals from (instantiated-type ... (actuals ...))
                   ;; For (new-instance): 3rd element directly
                   (bindings-clause
                    (let find-bindings ((r (if (eq? (sexp-tag item) 'new-instance)
                                              (cdr (cddr item))
                                              ;; (instance name type (actuals) (bindings))
                                              ;; has 5+ elements; short instances from
                                              ;; parser may have only 3 (name + type-expr).
                                              (if (> (length item) 4)
                                                  (cdr (cdddr item))
                                                  '()))))
                      (cond
                        ((null? r) #f)
                        ((and (pair? (car r))
                              (eq? (sexp-tag (car r)) 'bindings))
                         (car r))
                        (else (find-bindings (cdr r))))))
                   ;; If no non-empty (bindings ...), try extracting from
                   ;; (instantiated-type type (actuals arg1 arg2 ...))
                   (binding-exprs
                    (if (and bindings-clause
                             (not (null? (get-bindings-exprs bindings-clause))))
                        (get-bindings-exprs bindings-clause)
                        (if (and (pair? type-expr)
                                 (eq? (sexp-tag type-expr) 'instantiated-type))
                            (let ((actuals-node
                                   (let find-actuals ((r (cdr type-expr)))
                                     (cond ((null? r) #f)
                                           ((and (pair? (car r))
                                                 (eq? (sexp-tag (car r)) 'actuals))
                                            (car r))
                                           (else (find-actuals (cdr r)))))))
                              (if actuals-node (get-actuals-exprs actuals-node) '()))
                            '())))
                   ;; Pair port names with binding expressions
                   (port-bindings '())
                   (inst-straps '()))

              ;; Match each binding to the corresponding port
              (let pair-up ((pnames port-names) (bexprs binding-exprs))
                (if (and (not (null? pnames)) (not (null? bexprs)))
                    (let* ((pname (car pnames))
                           (bexpr (car bexprs))
                           (chan-name (cast3c-resolve-binding bexpr)))
                      (if chan-name
                          ;; Normal channel binding
                          (set! port-bindings
                                (cons (make-topo-binding pname chan-name)
                                      port-bindings))
                          ;; Strap port (literal value)
                          (let ((val (cast3c-resolve-strap-value bexpr)))
                            (if val
                                (set! inst-straps
                                      (cons (make-topo-strap inst-name pname val)
                                            inst-straps)))))
                      (pair-up (cdr pnames) (cdr bexprs)))))

              (set! instances
                    (cons (make-topo-instance
                           inst-name proc-name (reverse port-bindings))
                          instances))
              (set! straps (append inst-straps straps))))

           ;; Skip other items (aliases, elab-loop, etc.)
           (else #f)))
       items)

      ;; Post-pass: resolve channel widths from process port types.
      ;; When chan-decl has no type info (just slack) or the type is
      ;; unresolved, we get width from the process definition's port
      ;; types, which the elaborator has already resolved.
      (let ((resolved-channels
             (if (or top topo-node)
                 ;; Build a map: channel-name → width from process ports
                 (let ((chan-width-map '()))
                   ;; For each instance, look up the process definition
                   ;; and match port types to channel bindings
                   (for-each
                    (lambda (inst)
                      (let* ((ptype (tinst-proc-type inst))
                             (proc-def (cast3c-find-process-by-name
                                        design ptype)))
                        (if proc-def
                            (let* ((ports (cast3c-get-ports proc-def))
                                   (bindings (tinst-bindings inst)))
                              (for-each
                               (lambda (b)
                                 (let* ((port-name (tbind-port b))
                                        (chan-name (tbind-channel b))
                                        ;; Find port in process def
                                        (port-entry
                                         (let ploop ((ps ports))
                                           (cond
                                             ((null? ps) #f)
                                             ((equal? (get-port-name (car ps))
                                                      port-name)
                                              (car ps))
                                             (else (ploop (cdr ps)))))))
                                   (if port-entry
                                       (let* ((pty (get-port-type port-entry))
                                              (w (cond
                                                  ((and (chp3-mode?)
                                                        (pair? pty)
                                                        (eq? (car pty) 'boolean))
                                                   'bool)
                                                  ((and (chp3-mode?)
                                                        (pair? pty)
                                                        (eq? (car pty) 'record-type))
                                                   (list 'record
                                                         (cast3c-record-type-name pty)
                                                         (cast3c-type-bit-width pty)))
                                                  (else (cast3c-type-bit-width pty)))))
                                         (if (or (eq? w 'bool)
                                                 (and (pair? w) (eq? (car w) 'record))
                                                 (and (number? w) (> w 0)))
                                             (if (not (assoc chan-name
                                                             chan-width-map))
                                                 (set! chan-width-map
                                                       (cons (cons chan-name w)
                                                             chan-width-map))))))))
                               bindings)))))
                    instances)
                   ;; Update channels with resolved widths
                   (map (lambda (ch)
                          (let ((resolved (assoc (tchan-name ch)
                                                 chan-width-map)))
                            (if resolved
                                (make-topo-channel (tchan-name ch)
                                                   (cdr resolved)
                                                   (tchan-slack ch)
                                                   (tchan-cspc-type ch))
                                ch)))
                        channels))
                 ;; No topology or top process — use original widths
                 channels)))

        (make-topology top-name
                       (reverse resolved-channels)
                       (reverse instances)
                       (reverse straps))))))


;; ===================================================================
;; 2b. Flatten hierarchical topology
;; ===================================================================
;;
;; When a topology instance references a proc-type that itself has a
;; (topology ...) node in the flat design, inline that sub-topology:
;; replace the single instance with its sub-channels (prefixed by
;; instance name) and sub-instances, mapping the outer bindings to
;; the inner topology's external ports.

(define (cast3c-flatten-topology topology flat-design)
  ;; Collect all topology nodes from the flat design, keyed by name
  (define sub-topos '())
  (for-each
   (lambda (node)
     (if (and (pair? node) (eq? (sexp-tag node) 'topology))
         (set! sub-topos (cons (cons (get-topo-node-name node) node)
                               sub-topos))))
   (get-design-items flat-design))

  ;; If no sub-topologies, nothing to flatten
  (if (null? sub-topos)
      topology
      (let ((sys-name (topo-name topology))
            (new-channels (topo-channels topology))
            (new-instances '())
            (new-straps (topo-straps topology)))

        (for-each
         (lambda (inst)
           (let* ((iname (tinst-name inst))
                  (ptype (tinst-proc-type inst))
                  (bindings (tinst-bindings inst))
                  (sub-entry (assoc ptype sub-topos)))

             (if (not sub-entry)
                 ;; Leaf instance — keep as-is
                 (set! new-instances (cons inst new-instances))

                 ;; Hierarchical instance — inline sub-topology
                 (let* ((sub-topo-node (cdr sub-entry))
                        ;; Extract the sub-topology using the same extractor
                        (sub-topo (cast3c-extract-topology-from-node
                                   sub-topo-node flat-design))
                        (sub-channels (topo-channels sub-topo))
                        (sub-instances (topo-instances sub-topo))
                        ;; Build port→channel mapping from outer bindings.
                        ;; The outer bindings map formal port names to
                        ;; channels in the parent scope.
                        (port-map (map (lambda (b)
                                        (cons (tbind-port b)
                                              (tbind-channel b)))
                                      bindings)))

                   ;; Add prefixed sub-channels (internal channels only)
                   (for-each
                    (lambda (ch)
                      (let* ((cname (tchan-name ch))
                             ;; If this channel is an external port of the
                             ;; sub-topology, it maps to a parent channel
                             (mapped (assoc cname port-map)))
                        (if (not mapped)
                            ;; Internal channel — prefix with instance name
                            (set! new-channels
                                  (cons (make-topo-channel
                                         (string-append iname "_" cname)
                                         (tchan-width ch)
                                         (tchan-slack ch)
                                         (tchan-cspc-type ch))
                                        new-channels)))))
                    sub-channels)

                   ;; Add sub-instances with remapped bindings
                   (for-each
                    (lambda (si)
                      (let* ((si-bindings (tinst-bindings si))
                             ;; Remap each binding's channel name:
                             ;; - If it maps to an external port, use
                             ;;   the parent's channel name
                             ;; - Otherwise, prefix with instance name
                             (remapped
                              (map (lambda (b)
                                     (let* ((chan (tbind-channel b))
                                            (mapped (assoc chan port-map)))
                                       (make-topo-binding
                                        (tbind-port b)
                                        (if mapped
                                            (cdr mapped)
                                            (string-append iname "_" chan)))))
                                   si-bindings)))
                        (set! new-instances
                              (cons (make-topo-instance
                                     (string-append iname "." (tinst-name si))
                                     (tinst-proc-type si)
                                     remapped)
                                    new-instances))))
                    sub-instances)))))
         (topo-instances topology))

        (make-topology sys-name
                       new-channels
                       (reverse new-instances)
                       new-straps))))

;; Extract topology from a standalone (topology "Name" items...) node.
;; This is a lightweight version of cast3c-extract-topology that
;; works on an already-extracted topology node rather than scanning
;; the whole design for a process with subcells.
(define (cast3c-extract-topology-from-node topo-node flat-design)
  (let ((name (get-topo-node-name topo-node))
        (items (get-topo-node-items topo-node))
        (channels '())
        (instances '())
        (straps '()))

    (for-each
     (lambda (item)
       (cond
         ;; Channel declaration
         ((and (pair? item) (eq? (sexp-tag item) 'chan-decl))
          (let* ((cname (get-chan-decl-name item))
                 (ctype (get-chan-decl-type item))
                 (is-chan (and (pair? ctype)
                              (eq? (sexp-tag ctype) 'channel-type)))
                 (width (if is-chan
                            (cast3c-channel-type-width ctype)
                            (error "cast3c-topology: chan-decl type is not a channel-type" cname ctype)))
                 (cspc-ty (if is-chan
                              (cast3c-channel-cspc-type ctype)
                              #f))
                 (slack-clause (get-chan-decl-rest item))
                 (slack (if (and (not (null? slack-clause))
                                 (pair? (car slack-clause))
                                 (eq? (sexp-tag (car slack-clause)) 'slack))
                            (cast3c-extract-slack-value
                             (get-slack-expr (car slack-clause)))
                            *cast3c-default-slack*)))
            (set! channels (cons (make-topo-channel cname width slack cspc-ty) channels))))

         ;; Instance
         ((and (pair? item) (eq? (sexp-tag item) 'instance))
          (let* ((inst-name (get-instance-name item))
                 (type-expr (get-instance-type-expr item))
                 (proc-name-raw (cast3c-instance-proc-name type-expr))
                 (proc-name (or proc-name-raw
                                (cast3c-instance-source-intf item)
                                inst-name))
                 ;; Get port names from process def or parsed file
                 (proc-def (cast3c-find-process-by-name flat-design proc-name))
                 (port-names
                  (cond
                    (proc-def (cast3c-get-port-names proc-def))
                    (else
                     (let ((path (find-source-file proc-name)))
                       (if path
                           (let ((fresh (parse-cast3-file path)))
                             (if fresh
                                 (cast3c-get-port-names-from-parsed fresh)
                                 '()))
                           '())))))
                 ;; Get binding expressions from instantiated-type actuals
                 (binding-exprs
                  (if (and (pair? type-expr)
                           (eq? (sexp-tag type-expr) 'instantiated-type))
                      (let ((actuals-node
                             (let find-a ((r (cdr type-expr)))
                               (cond ((null? r) #f)
                                     ((and (pair? (car r))
                                           (eq? (sexp-tag (car r)) 'actuals))
                                      (car r))
                                     (else (find-a (cdr r)))))))
                        (if actuals-node (get-actuals-exprs actuals-node) '()))
                      '()))
                 ;; Pair port names with bindings
                 (port-bindings '()))

            (let pair-up ((pnames port-names) (bexprs binding-exprs))
              (if (and (not (null? pnames)) (not (null? bexprs)))
                  (let* ((pname (car pnames))
                         (bexpr (car bexprs))
                         (chan-name (cast3c-resolve-binding bexpr)))
                    (if chan-name
                        (set! port-bindings
                              (cons (make-topo-binding pname chan-name)
                                    port-bindings)))
                    (pair-up (cdr pnames) (cdr bexprs)))))

            (set! instances
                  (cons (make-topo-instance
                         inst-name proc-name (reverse port-bindings))
                        instances))))

         (else #f)))
     items)

    ;; Resolve channel widths from process port types
    (let ((chan-width-map '()))
      (for-each
       (lambda (inst)
         (let* ((ptype (tinst-proc-type inst))
                (proc-def (cast3c-find-process-by-name flat-design ptype)))
           (if proc-def
               (let* ((ports (cast3c-get-ports proc-def))
                      (bindings (tinst-bindings inst)))
                 (for-each
                  (lambda (b)
                    (let* ((port-name (tbind-port b))
                           (chan-name (tbind-channel b))
                           (port-entry
                            (let ploop ((ps ports))
                              (cond
                                ((null? ps) #f)
                                ((equal? (get-port-name (car ps)) port-name)
                                 (car ps))
                                (else (ploop (cdr ps)))))))
                      (if port-entry
                          (let* ((pty (get-port-type port-entry))
                                 (w (cond
                                      ((and (chp3-mode?) (pair? pty)
                                            (eq? (car pty) 'boolean))
                                       'bool)
                                      ((and (chp3-mode?) (pair? pty)
                                            (eq? (car pty) 'record-type))
                                       (list 'record
                                             (cast3c-record-type-name pty)
                                             (cast3c-type-bit-width pty)))
                                      (else (cast3c-type-bit-width pty)))))
                            (if (or (eq? w 'bool)
                                    (and (pair? w) (eq? (car w) 'record))
                                    (and (number? w) (> w 0)))
                                (if (not (assoc chan-name chan-width-map))
                                    (set! chan-width-map
                                          (cons (cons chan-name w)
                                                chan-width-map))))))))
                  bindings)))))
       (reverse instances))

      (let ((resolved (map (lambda (ch)
                             (let ((r (assoc (tchan-name ch) chan-width-map)))
                               (if r
                                   (make-topo-channel (tchan-name ch) (cdr r) (tchan-slack ch)
                                                      (tchan-cspc-type ch))
                                   ch)))
                           (reverse channels))))
        (make-topology name resolved (reverse instances) (reverse straps))))))


;; ===================================================================
;; 3. Generate top-level M3 module
;; ===================================================================

;; The generated module follows the pattern of cspc's GenBuilder +
;; m3-write-main!.  It creates:
;;   - A BuildSimulation() procedure that allocates channels and
;;     process instances
;;   - A BEGIN block that calls BuildSimulation() then runs the
;;     scheduler
;;
;; proc-modules: list of (proc-name . escaped-module-name) pairs
;;   giving the M3 module name for each compiled process type.

(define *topo-nl* (string #\newline))

(define (cast3c-emit-toplevel-m3 topology proc-modules)
  (let* ((sys-name (topo-name topology))
         (channels (topo-channels topology))
         (instances (topo-instances topology))
         (straps (topo-straps topology))
         (nl *topo-nl*)
         (lines '()))

    ;; Accumulate output lines
    (define (emit . parts)
      (set! lines (cons (apply string-append parts) lines)))

    ;; Look up the escaped M3 module name for a process type
    (define (module-for proc-name)
      (let ((entry (assoc proc-name proc-modules)))
        (if entry
            (cdr entry)
            ;; Default: use m3-ident escaping
            (string-append "m3__" proc-name))))

    ;; M3 identifier escaping — must match cspc's codegen-m3.scm
    ;; m3-ident convention: underscore → _95_, dot → _46_, etc.
    (define (m3-escape name)
      (let loop ((i 0) (result ""))
        (if (= i (string-length name))
            result
            (let ((c (string-ref name i)))
              (loop (+ i 1)
                    (string-append
                     result
                     (cond ((char=? c #\_) "_95_")
                           ((char=? c #\.) "_46_")
                           ((char=? c #\() "_40_")
                           ((char=? c #\)) "_41_")
                           ((char=? c #\,) "_44_")
                           ((char=? c #\-) "_45_")
                           ((char=? c #\ ) "_20_")
                           (else (string c)))))))))

    ;; Determine channel types needed
    (define (chan-type-name width)
      (cond ((eq? width 'bool) "BoolChan")
            ((and (pair? width) (eq? (car width) 'record))
             (let ((rn (cadr width)))
               (string-append "struct_"
                              (m3-safe-name (if (symbol? rn) (symbol->string rn) rn))
                              "_Chan")))
            (else (string-append "UInt" (number->string width) "Chan"))))

    ;; Collect unique channel type names
    (define (unique-chan-types)
      (let loop ((chs channels) (seen '()))
        (cond
          ((null? chs) (reverse seen))
          (else
           (let ((tname (chan-type-name (tchan-width (car chs)))))
             (if (member tname seen)
                 (loop (cdr chs) seen)
                 (loop (cdr chs) (cons tname seen))))))))

    ;; Collect unique process module names
    (define (unique-proc-modules)
      (let loop ((insts instances) (seen '()))
        (cond
          ((null? insts) (reverse seen))
          (else
           (let ((mod (module-for (tinst-proc-type (car insts)))))
             (if (member mod seen)
                 (loop (cdr insts) seen)
                 (loop (cdr insts) (cons mod seen))))))))

    ;; -- Header --
    (emit "MODULE " (m3-escape sys-name) " EXPORTS Main;" nl)
    (emit nl)

    ;; -- Imports --
    (emit "IMPORT CspCompiledScheduler1 AS Scheduler;" nl)
    (emit "IMPORT CspSim;" nl)
    (emit "IMPORT TextSet;" nl)
    (emit nl)

    ;; Import channel types
    (for-each
     (lambda (ct)
       (emit "IMPORT " ct ";" nl))
     (unique-chan-types))
    (emit nl)

    ;; Import process modules
    (for-each
     (lambda (mod)
       (emit "IMPORT " mod ";" nl))
     (unique-proc-modules))
    (emit nl)

    ;; -- BuildSimulation procedure --
    (emit "PROCEDURE BuildSimulation(restrict : TextSet.T := NIL) =" nl)
    (emit "  VAR" nl)

    ;; Collect external port channels: bindings that reference channels
    ;; not in the chan-decl list. These are ports of the top-level
    ;; process (e.g. LoadAddr, LoadData, Result). Default to UInt32Chan
    ;; with slack 1.
    (let* ((known-names (map tchan-name channels))
           (ext-chans
            (let ((seen '()) (result '()))
              (for-each
               (lambda (inst)
                 (for-each
                  (lambda (b)
                    (let ((cname (tbind-channel b)))
                      (if (and (not (member cname known-names))
                               (not (member cname seen)))
                          (begin
                            (set! seen (cons cname seen))
                            (set! result
                                  (cons (make-topo-channel cname
                                    (error "cast3c-topology: cannot determine width of inferred channel" cname) 1 #f) result))))))
                  (tinst-bindings inst)))
               instances)
              (reverse result)))
           (all-channels (append channels ext-chans)))

    ;; Channel variable declarations
    (let ((cid 0))
      (for-each
       (lambda (ch)
         (let* ((cname (m3-escape (tchan-name ch)))
                (ctype (chan-type-name (tchan-width ch))))
           (emit "    " cname " := " ctype ".New(\""
                 (tchan-name ch) "\", id := "
                 (number->string cid) ", slack := "
                 (number->string (tchan-slack ch)) ");" nl)
           (set! cid (+ cid 1))))
       all-channels))

    (emit "  BEGIN" nl)

    ;; Process instance creation
    (for-each
     (lambda (inst)
       (let* ((iname (tinst-name inst))
              (mod (module-for (tinst-proc-type inst)))
              (bindings (tinst-bindings inst)))
         ;; Restrict guard
         (emit "    IF restrict = NIL OR restrict.member(\""
               iname "\") THEN" nl)
         (emit "      EVAL " mod ".Build(\"" iname "\"" nl)

         ;; Port bindings as keyword arguments to Build()
         (for-each
          (lambda (b)
            (emit "        , m3__" (m3-escape (tbind-port b)) " := "
                  (m3-escape (tbind-channel b)) nl))
          bindings)

         ;; System ports (always NIL for top-level simulation)
         (emit "        , m3__Vdd := NIL" nl)
         (emit "        , m3__GND := NIL" nl)
         (emit "        , m3___95_RESET := NIL" nl)
         (emit "        , m3__START := NIL" nl)
         (emit "        , m3__DLY := NIL" nl)
         (emit "        , m3__CAPTURE := NIL" nl)
         (emit "        , m3__PASSTHRU := NIL" nl)
         (emit "        , m3__INJECT := NIL" nl)

         (emit "      )" nl)

         ;; Strap ports: set frame fields directly
         (let ((inst-straps
                (cast3c-topo-filter (lambda (s) (equal? (tstrap-inst s) iname))
                        straps)))
           (for-each
            (lambda (s)
              (emit "      (* strap port " (tstrap-port s) " *)" nl))
            inst-straps))

         (emit "    END;" nl)))
     instances)

    (emit "  END BuildSimulation;" nl)
    (emit nl)

    ;; -- Main body --
    (emit "BEGIN" nl)
    (emit "  BuildSimulation();" nl)
    (emit "  Scheduler.SchedulingLoop(0, FALSE, FALSE, FALSE, NIL)" nl)
    (emit "END " (m3-escape sys-name) "." nl)

    ;; Assemble output
    (apply string-append (reverse lines)))))


;; ===================================================================
;; 4. Write the top-level M3 module to disk
;; ===================================================================

(define (cast3c-write-toplevel! topology proc-modules)
  (let* ((sys-name (topo-name topology))
         (escaped (let loop ((i 0) (result ""))
                    (if (= i (string-length sys-name))
                        result
                        (let ((c (string-ref sys-name i)))
                          (loop (+ i 1)
                                (string-append
                                 result
                                 (cond ((char=? c #\.) "_46_")
                                       (else (string c)))))))))
         (filename (string-append (build-dir) escaped ".m3"))
         (code (cast3c-emit-toplevel-m3 topology proc-modules)))

    ;; Ensure build directory
    (system (string-append "mkdir -p " (build-dir)))

    (let ((port (open-output-file filename)))
      (display code port)
      (close-output-port port))

    (display (string-append "cast3c-topology: wrote " filename))
    (newline)
    filename))


;; ===================================================================
;; 5. Multi-process compilation driver
;; ===================================================================

;; Compile all leaf processes in a flat-design, then generate
;; the top-level module.
;;
;; This calls cast3c-compile-sexp! for each leaf process and
;; collects the escaped module names, then generates the
;; top-level wiring module.

(define (cast3c-compile-design! design)
  ;; Validate input
  (if (not (and (pair? design) (eq? (sexp-tag design) 'flat-design)))
      (error "cast3c-compile-design!: expected (flat-design ...)"))

  ;; Step 0: Register constants FIRST, substitute them in the design,
  ;; THEN register functions.  This ensures func-def bodies have
  ;; constants resolved (e.g. MASK32 → 4294967295) before they go
  ;; into the persisted func table.  Without this ordering, the
  ;; inlined function bodies retain (ident "MASK32") references that
  ;; the per-process compilation can't resolve (the per-process
  ;; wrapper has no const-defs).
  (set! *cast3c-constants* '())
  (set! *cast3c-iface-constants* '())
  (cast3c-register-constants! design)
  (let ((design (if (null? *cast3c-constants*)
                    design
                    (cast3c-substitute-constants design))))
    (cast3c-register-procs! design)
    (cast3c-reset-records!)
    (cast3c-process-type-defs! design)

    ;; Check: does the design have subcells or a topology node (multi-process)?
    ;; If neither, fall through to single-process compilation.
    (let ((top (cast3c-find-top-process design))
          (topo-node (cast3c-find-topology-node design)))
      (if (and (not top) (not topo-node))
          ;; SINGLE-PROCESS PATH: no subcells or topology, compile the one leaf process.
          ;; Build a wrapper in (cast3-file ...) format and use
          ;; cast3c-compile-sexp! directly.
          (let* ((procs (cast3c-topo-filter
                         (lambda (p)
                           (and (pair? p) (eq? (sexp-tag p) 'process)
                                ;; Exclude non-chp processes (type-only etc.)
                                (let has-chp ((blocks (get-process-blocks p)))
                                  (cond ((null? blocks) #f)
                                        ((and (pair? (car blocks))
                                              (eq? (sexp-tag (car blocks)) 'chp))
                                         #t)
                                        (else (has-chp (cdr blocks)))))))
                         (get-design-items design)))
                 (proc (if (pair? procs) (car procs) #f)))
            (if (not proc)
                (error "cast3c-compile-design!: no compilable process found"))
            (display (string-append "cast3c: single-process mode (no subcells): "
                                    (get-process-mod-name proc)))
            (newline)
            (let* ((func-defs (cast3c-extract-proc-defs design))
                   (wrapper (cast3c-build-single-process-sexp
                             proc func-defs)))
              (cast3c-compile-sexp! wrapper)))

    ;; MULTI-PROCESS PATH: has subcells, extract topology.
    (begin

    ;; Step 1: Extract topology
    (display "cast3c-topology: extracting topology...") (newline)
    (let* ((topology (cast3c-extract-topology design))
           (sys-name (topo-name topology))
           (instances (topo-instances topology))
           (channels (topo-channels topology)))

      (display (string-append "cast3c-topology: system '" sys-name "': "
                              (number->string (length channels)) " channels, "
                              (number->string (length instances)) " instances"))
      (newline)

      ;; Step 1b: Verify port type compatibility on each channel.
      ;; All ports connected to the same channel must have structurally
      ;; identical types (LRM Section 5.2).  Fatal error on mismatch.
      (cast3c-check-channel-types! topology design)

      ;; Step 2: Compile each leaf process
      ;; Collect (proc-name . escaped-module-name) pairs
      (let ((proc-modules '())
            (compiled-types '()))

        (for-each
         (lambda (inst)
           (let* ((proc-type (tinst-proc-type inst))
                  (already (assoc proc-type compiled-types)))
             (if (not already)
                 ;; Compile this process type
                 (let* ((proc-def (cast3c-find-process-by-name
                                   design proc-type)))
                   (if proc-def
                       (let ((wrapper (cast3c-build-single-process-sexp
                                       proc-def)))
                         (display (string-append
                                   "cast3c-topology: compiling process "
                                   proc-type))
                         (newline)
                         (cast3c-compile-sexp! wrapper)

                         ;; The escaped module name follows m3-ident
                         ;; convention (same as codegen-m3).
                         (let ((escaped (string-append "m3__" proc-type)))
                           (set! proc-modules
                                 (cons (cons proc-type escaped)
                                       proc-modules))
                           (set! compiled-types
                                 (cons (cons proc-type escaped)
                                       compiled-types))))
                       (begin
                         (display (string-append
                                   "cast3c-topology: WARNING: no definition for "
                                   proc-type))
                         (newline)))))))
         instances)

        ;; Step 3: Generate top-level module
        (display "cast3c-topology: generating top-level module...")
        (newline)
        (cast3c-write-toplevel! topology proc-modules)

        ;; Step 4: Report
        (display "cast3c-topology: compilation complete.")
        (newline)
        topology)))))))  ;; close let-proc-modules, let*-topology, begin, if-not-top, let-top, let-design


;; ===================================================================
;; 6. Helper: wrap a process definition as a cast3-file for
;;    cast3c-compile-sexp!
;; ===================================================================

;; cast3c-compile-sexp! expects (cast3-file ... (module "Name" ...
;;   (reveal "T" (process (chp ...)))))
;; We construct this from a flat-design process record:
;;   (process "Name" "T" (ports ...) (chp ...))

(define (cast3c-build-single-process-sexp proc-def . extra-items)
  ;; extra-items: optional list of additional nodes (e.g. func-defs)
  ;; to include in the module alongside the process reveal.
  (let* ((mod-name (get-process-mod-name proc-def))
         (type-name (get-process-type-name proc-def))
         (ports-node (get-process-ports-node proc-def))
         ;; Extract blocks (chp, subcells, etc.), excluding
         ;; (process-type ...) which the elaborator inlines but
         ;; which cast3c-compile-sexp! doesn't expect here — we
         ;; reconstruct it from the (ports ...) node below.
         (blocks (cast3c-topo-filter
                  (lambda (b) (not (and (pair? b)
                                        (eq? (sexp-tag b) 'process-type))))
                  (get-process-blocks proc-def)))
         ;; Build port list for process-type
         (port-list (if (and (pair? ports-node)
                             (eq? (sexp-tag ports-node) 'ports))
                        (get-ports-items ports-node)
                        '()))
         ;; Build the process-type with ports
         (proc-type (cons 'process-type port-list))
         ;; Flatten extra-items (comes as a rest list)
         (extras (if (and (pair? extra-items) (pair? (car extra-items)))
                     (car extra-items)
                     extra-items)))

    ;; Construct a cast3-file with an interface (for port extraction)
    ;; and a module (for the CHP body + func-defs)
    `(cast3-file
       (interface ,mod-name
         (type-opaque ,type-name ,proc-type))
       (module ,mod-name (exports ,mod-name)
         ,@extras
         (reveal ,type-name
           (process ,@blocks))))))


;; ===================================================================
;; 7. Convenience: compile a flat-design from a file
;; ===================================================================

(define (cast3c-compile-design-file! filename)
  (display (string-append "cast3c-topology: loading " filename))
  (newline)
  (let ((design (call-with-input-file filename read)))
    (cast3c-compile-design! design))
  (sampling-profiler-stop)
  (set! dis *real-dis*)
  (sampling-profiler-report 30))


;; ===================================================================
;; 8. Topology pretty-printer (for debugging)
;; ===================================================================

(define (cast3c-print-topology topology)
  (display (string-append "System: " (topo-name topology)))
  (newline)
  (display "Channels:")
  (newline)
  (for-each
   (lambda (ch)
     (display (string-append "  " (tchan-name ch)
                             " : channel("
                             (if (eq? (tchan-width ch) 'bool)
                                 "bool"
                                 (number->string (tchan-width ch))) ")"))
     (newline))
   (topo-channels topology))
  (display "Instances:")
  (newline)
  (for-each
   (lambda (inst)
     (display (string-append "  " (tinst-name inst)
                             " : " (tinst-proc-type inst)))
     (newline)
     (for-each
      (lambda (b)
        (display (string-append "    " (tbind-port b)
                                " => " (tbind-channel b)))
        (newline))
      (tinst-bindings inst)))
   (topo-instances topology))
  (if (not (null? (topo-straps topology)))
      (begin
        (display "Straps:")
        (newline)
        (for-each
         (lambda (s)
           (display (string-append "  " (tstrap-inst s)
                                   "." (tstrap-port s)
                                   " = " (number->string (tstrap-value s))))
           (newline))
         (topo-straps topology)))))


;; (First copy of cast3c-topology-one! removed — second copy below
;;  has additional leaf-parsing logic and overrides it.)


;; ===================================================================
;; 10. cast3c -gen-types entry point
;; ===================================================================
;;
;; (cast3c-gen-types! '("f1.imports" ...) "out-dir")
;;
;; Reads .imports files, deduplicates, and generates UIntN type modules.

(define (cast3c-gen-types! import-files out-dir)
  (set! *build-dir* (string-append out-dir "/"))
  (system (string-append "mkdir -p " *build-dir*))

  (let ((needed '())
        (seen '()))

    ;; Read and deduplicate
    (for-each
     (lambda (fn)
       (display (string-append "cast3c -gen-types: reading " fn)) (newline)
       (let ((data (call-with-input-file fn read)))
         (for-each
          (lambda (entry)
            (if (pair? entry)
                (let ((key (string-append
                            (symbol->string (car entry)) "."
                            (let ((v (cdr entry)))
                              (cond ((number? v) (number->string v))
                                    ((symbol? v) (symbol->string v))
                                    ((string? v) v)
                                    (else (stringify v)))))))
                  (if (not (member key seen))
                      (begin
                        (set! seen (cons key seen))
                        (set! needed (cons entry needed)))))))
          data)))
     import-files)

    ;; Generate type modules
    (let ((mkfn (string-append *build-dir* "_cast3_types.tmpl"))
          (mkwr #f))
      (set! mkwr (FileWr.Open mkfn))
      (define (mkwrite . x) (Wr.PutText mkwr (apply string-append x)))

      (mkwrite "% _cast3_types.tmpl — generated by cast3c -gen-types" *topo-nl*)
      (mkwrite "% Include this in your m3makefile." *topo-nl*)

      (for-each
       (lambda (entry)
         (display (string-append "  m3-make-intf : " (stringify entry)))
         (newline)
         (m3-make-intf mkwrite entry))
       needed)

      (Wr.Close mkwr)

      (display (string-append "cast3c -gen-types: wrote " (number->string (length needed))
                              " type(s) to " *build-dir*))
      (newline))))


;; ===================================================================
;; cast3c -topology entry point
;; ===================================================================
;;
;; (cast3c-topology-one! "file.cast3" '("dir1" ...) "out-dir")
;;
;; Parses and elaborates a topology .cast3 file, extracts the subcells,
;; and generates the top-level M3 wiring module.

(define (cast3c-topology-one! root-file search-path out-dir)
  (ensure-elaborator-loaded!)
  (set! *build-dir* (string-append out-dir "/"))
  (system (string-append "mkdir -p " *build-dir*))

  (let* ((m3u (Env.Get "M3UTILS"))
         (cast3-root (if m3u (string-append m3u "/cast3") "."))
         (parser (string-append cast3-root "/parse/" *target* "/cast3fe")))

    (elab-set-parser! parser)
    ;; Root file directory first, then user search path, then cwd.
    ;; This ensures we find the correct version of process files
    ;; (e.g., pipeline/Fetch.cast3 before minimips/Fetch.cast3).
    (elab-set-search-path! (append (list (file-directory root-file))
                                   search-path
                                   (list ".")))
    (elab-reset-caches!)

    (display (string-append "cast3c -topology: parsing " root-file)) (newline)
    (let ((parsed (parse-cast3-file root-file)))
      (if (not parsed)
          (error (string-append "cast3c -topology: parse failed for " root-file)))

      (display "cast3c -topology: elaborating...") (newline)
      (let* ((flat (elaborate parsed)))

        ;; Register type-defs from the design for struct table
        (cast3c-reset-records!)
        (cast3c-process-type-defs! flat)

        ;; Parse leaf process files to populate the parsed-files cache.
        ;; The elaborator doesn't include imported process definitions
        ;; in the flat design, so we parse them here to get port names.
        (let parse-leaf-procs ((nodes (get-design-items flat)))
          (cond
            ((null? nodes) #f)
            ((and (pair? (car nodes))
                  (eq? (sexp-tag (car nodes)) 'process))
             (let* ((proc (car nodes)))
               ;; Look for subcells with instances
               (let find-sub ((blocks (get-process-blocks proc)))
                 (cond
                   ((null? blocks) #f)
                   ((and (pair? (car blocks))
                         (eq? (sexp-tag (car blocks)) 'subcells))
                    (for-each
                     (lambda (item)
                       (if (and (pair? item)
                                (eq? (sexp-tag item) 'instance))
                           (let* ((type-expr (get-instance-type-expr item))
                                  (proc-name (cast3c-instance-proc-name type-expr)))
                             (if (and proc-name
                                      (not (cast3c-find-process-by-name flat proc-name)))
                                 ;; Parse the leaf file to cache it
                                 (let ((filename (string-append proc-name ".cast3")))
                                   (let try-dir ((dirs *elab-search-path*))
                                     (if (not (null? dirs))
                                         (let ((path (string-append (car dirs) "/" filename)))
                                           (if (= 0 (system (string-append "test -f '" path "'")))
                                               (begin
                                                 (display (string-append
                                                   "  topo: parsing " path
                                                   " for port names"))
                                                 (newline)
                                                 (let ((parsed-leaf (parse-cast3-file path)))
                                                   (if parsed-leaf
                                                       (*elab-parsed-files* 'insert
                                                         proc-name parsed-leaf))))
                                               (try-dir (cdr dirs)))))))))))
                     (get-subcells-items (car blocks))))
                   (else (find-sub (cdr blocks))))))
             (parse-leaf-procs (cdr nodes)))
            (else (parse-leaf-procs (cdr nodes)))))

        ;; Extract and flatten topology
        (display "cast3c -topology: extracting topology...") (newline)
        (let* ((raw-topology (cast3c-extract-topology flat))
               (topology (cast3c-flatten-topology raw-topology flat)))

          (if (not (= (length (topo-instances raw-topology))
                      (length (topo-instances topology))))
              (begin
                (display (string-append "cast3c -topology: flattened "
                  (number->string (length (topo-instances raw-topology)))
                  " -> " (number->string (length (topo-instances topology)))
                  " instances"))
                (newline)))

          ;; Check port type compatibility on each channel
          (cast3c-check-channel-types! topology flat)

          ;; Build proc-modules list: each instance type maps to m3__Name
          (let ((proc-modules
                 (let loop ((insts (topo-instances topology)) (seen '()) (acc '()))
                   (if (null? insts) (reverse acc)
                       (let ((ptype (tinst-proc-type (car insts))))
                         (if (assoc ptype seen)
                             (loop (cdr insts) seen acc)
                             (loop (cdr insts)
                                   (cons (cons ptype ptype) seen)
                                   (cons (cons ptype
                                               (string-append "m3__" ptype))
                                         acc))))))))

            ;; Write the top-level module
            (cast3c-write-toplevel! topology proc-modules)
            (display (string-append "cast3c -topology: output in " *build-dir*))
            (newline)))))))


(display "cast3c-topology.scm loaded -- Phase F multi-process topology.")
(newline)
(display "  (cast3c-extract-topology design)         -- extract topology")
(newline)
(display "  (cast3c-emit-toplevel-m3 topology mods)  -- generate M3")
(newline)
(display "  (cast3c-compile-design! design)           -- full pipeline")
(newline)
