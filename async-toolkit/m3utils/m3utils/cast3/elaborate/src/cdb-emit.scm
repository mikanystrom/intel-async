; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; cdb-emit.scm — Emit SQL INSERT statements for the contract database
;;
;; Reads an elaborated (flat-design ...) S-expression and produces SQL
;; for populating the CDB-3 tables:
;;
;;   - module (E1): one per interface and module
;;   - description (E2): port signatures, CHP/PRS descriptions
;;   - instantiates (R1): from subcells
;;   - instance_parameter: generic parameter bindings
;;   - module_parameter: declared parameters of generics
;;   - property (E3) + assumes/guarantees (R2/R3): from assume/guarantee decls
;;
;; The input is the flat-design output from elaborate.scm.
;; The original (cast3-file ...) is also needed for interface info.
;;
;; Usage:
;;   (load "cdb-emit.scm")
;;   (cdb-emit-file "input.sexp")     ; reads cast3-file sexp
;;   (cdb-emit-flat design)           ; from elaborated flat-design
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; ===================================================================
;; 0. S-expression node accessors
;; ===================================================================
;;
;; Accessors for structured AST nodes processed in this file.
;; These replace bare car/cdr on known node types, per
;; coding-practices.tex.

;; Generic tag accessor for any tagged S-expression node.
;; (sexp-tag '(foo bar)) = (car '(foo bar)) = 'foo
(define (sexp-tag node) (car node))

;; Port node: (port "name" dir type)
;; (get-port-name p) = (cadr p) for (port NAME dir type)
(define (get-port-name p) (cadr p))
;; (get-port-dir p) = (caddr p) for (port name DIR type)
(define (get-port-dir p) (caddr p))
;; (get-port-type p) = (cadddr p) for (port name dir TYPE)
(define (get-port-type p) (cadddr p))

;; Ports container: (ports p1 p2 ...)
;; (get-ports-items ps) = (cdr ps) for (ports P1 P2 ...)
(define (get-ports-items ps) (cdr ps))

;; cast3-file: (cast3-file decl1 decl2 ...)
;; (get-cast3-file-decls sf) = (cdr sf) for (cast3-file D1 D2 ...)
(define (get-cast3-file-decls sf) (cdr sf))

;; flat-design: (flat-design proc1 proc2 ...)
;; (get-design-items d) = (cdr d) for (flat-design P1 P2 ...)
(define (get-design-items d) (cdr d))

;; Generic declaration name (shared by interface, module,
;; generic-interface, generic-module, interface-inst):
;; (get-decl-name d) = (cadr d) for (tag NAME ...)
(define (get-decl-name d) (cadr d))

;; Interface body: (interface "Name" decl1 decl2 ...)
;; (get-iface-body d) = (cddr d) for (interface name BODY...)
(define (get-iface-body d) (cddr d))

;; Contract node (assume/guarantee/invariant): (assume "label" statement)
;; (get-contract-label c) = (cadr c) for (assume LABEL stmt)
(define (get-contract-label c) (cadr c))
;; (get-contract-stmt c) = (caddr c) for (assume label STMT)
(define (get-contract-stmt c) (caddr c))

;; Generic-interface params node: (generic-interface "Name" (params ...) ...)
;; (get-generic-params g) = (caddr g)
(define (get-generic-params g) (caddr g))

;; Params container: (params p1 p2 ...)
;; (get-params-items p) = (cdr p) for (params P1 P2 ...)
(define (get-params-items p) (cdr p))

;; Param node: (param-nat "name"), (param-int "name"), etc.
;; (get-param-name p) = (cadr p) for (param-nat NAME)
(define (get-param-name p) (cadr p))

;; Interface-inst generic name: (interface-inst "Name" "Generic" (actuals ...))
;; (get-iface-inst-generic ii) = (caddr ii) for (interface-inst name GENERIC ...)
(define (get-iface-inst-generic ii) (caddr ii))

;; Process node: (process "ModName" "TypeName" (ports ...) block ...)
;; (get-process-mod-name p) = (cadr p)
(define (get-process-mod-name p) (cadr p))
;; (get-process-type-name p) = (caddr p)
(define (get-process-type-name p) (caddr p))
;; (get-process-ports-node p) = (cadddr p)
(define (get-process-ports-node p) (cadddr p))
;; (get-process-blocks p) — blocks following the ports node
(define (get-process-blocks p)
  (if (> (length p) 4) (cdr (cdddr p)) '()))

;; Subcells block: (subcells stmt ...)
;; (get-subcells-items sc) = (cdr sc) for (subcells S1 S2 ...)
(define (get-subcells-items sc) (cdr sc))

;; Instance statement: (instance "name" type-expr (actuals ...) ...)
;; (get-instance-name i) = (cadr i) for (instance NAME type ...)
(define (get-instance-name i) (cadr i))
;; (get-instance-type-expr i) = (caddr i) for (instance name TYPE ...)
(define (get-instance-type-expr i) (caddr i))
;; (get-instance-actuals i) = (cadddr i) for (instance name type ACTUALS ...)
(define (get-instance-actuals i) (cadddr i))

;; Qualified-type: (qualified-type "Module" "Type")
;; (get-qualified-type-module qt) = (cadr qt)
(define (get-qualified-type-module qt) (cadr qt))

;; Actuals: (actuals arg1 arg2 ...)
;; (get-actuals-exprs a) = (cdr a) for (actuals A1 A2 ...)
(define (get-actuals-exprs a) (cdr a))

;; Type expression parameter (one-param constructors):
;;   (nat-sugar-type expr), (bits-type expr), (sbits-type expr), etc.
;; (get-type-param ty) = (cadr ty)
(define (get-type-param ty) (cadr ty))

;; Range type: (nat-type lo hi), (int-type lo hi)
;; (get-range-type-lo ty) = (cadr ty)
(define (get-range-type-lo ty) (cadr ty))
;; (get-range-type-hi ty) = (caddr ty)
(define (get-range-type-hi ty) (caddr ty))

;; Enum type: (enum-type val1 val2 ...)
;; (get-enum-values ty) = (cdr ty)
(define (get-enum-values ty) (cdr ty))

;; Channel-type: (channel-type inner-type)
;; (get-channel-type-inner ct) = (cadr ct)
(define (get-channel-type-inner ct) (cadr ct))

;; Collected port tuple (from cdb-collect-flat): (name dir type-expr)
;; (get-port-tuple-name pt) = (car pt) for (NAME dir type)
(define (get-port-tuple-name pt) (car pt))
;; (get-port-tuple-dir pt) = (cadr pt) for (name DIR type)
(define (get-port-tuple-dir pt) (cadr pt))
;; (get-port-tuple-type pt) = (caddr pt) for (name dir TYPE)
(define (get-port-tuple-type pt) (caddr pt))

;; Collected subcell tuple (from cdb-collect-flat): (inst-name child-mod-name)
;; (get-subcell-tuple-inst st) = (car st) for (INST child)
(define (get-subcell-tuple-inst st) (car st))
;; (get-subcell-tuple-child st) = (cadr st) for (inst CHILD)
(define (get-subcell-tuple-child st) (cadr st))

;; Collected module record (from cdb-collect-flat):
;;   (mod-name type-name ports subcells has-chp has-subcells has-prs)
;; (get-modrec-name mr) = (car mr)
(define (get-modrec-name mr) (car mr))
;; (get-modrec-type mr) = (cadr mr)
(define (get-modrec-type mr) (cadr mr))
;; (get-modrec-ports mr) = (caddr mr)
(define (get-modrec-ports mr) (caddr mr))
;; (get-modrec-subcells mr) = (cadddr mr)
(define (get-modrec-subcells mr) (cadddr mr))

;; ===================================================================
;; SQL escaping
;; ===================================================================

(define (sql-escape str)
  ;; Escape single quotes for SQL strings
  (let loop ((i 0) (acc '()))
    (if (>= i (string-length str))
        (list->string (reverse acc))
        (let ((c (string-ref str i)))
          (if (char=? c #\')
              (loop (+ i 1) (cons #\' (cons #\' acc)))
              (loop (+ i 1) (cons c acc)))))))

(define (stringify-rest lst)
  (cond ((null? lst) "")
        ((pair? lst) (string-append " " (stringify (car lst))
                                    (stringify-rest (cdr lst))))
        (else (string-append " . " (stringify lst)))))

(define (sql-str val)
  (if (not val) "NULL"
      (string-append "'" (sql-escape (if (string? val) val
                                         (stringify val)))
                     "'")))

(define (stringify x)
  (cond ((string? x) x)
        ((symbol? x) (symbol->string x))
        ((number? x) (number->string x))
        ((boolean? x) (if x "true" "false"))
        ((pair? x) (string-append "(" (stringify (car x))
                                  (stringify-rest (cdr x)) ")"))
        ((null? x) "()")
        (else "?")))

;; ===================================================================
;; ID allocation
;; ===================================================================

(define *next-module-id* 1)
(define *next-desc-id* 1)
(define *next-prop-id* 1)
(define *next-param-id* 1)
(define *module-ids* '())   ;; alist: name -> id

(define (reset-ids!)
  (set! *next-module-id* 1)
  (set! *next-desc-id* 1)
  (set! *next-prop-id* 1)
  (set! *next-param-id* 1)
  (set! *module-ids* '()))

(define (alloc-module-id! name)
  (let ((existing (assoc name *module-ids*)))
    (if existing
        (cdr existing)
        (let ((id *next-module-id*))
          (set! *next-module-id* (+ id 1))
          (set! *module-ids* (cons (cons name id) *module-ids*))
          id))))

(define (lookup-module-id name)
  (let ((p (assoc name *module-ids*)))
    (if p (cdr p) #f)))

(define (alloc-desc-id!)
  (let ((id *next-desc-id*))
    (set! *next-desc-id* (+ id 1))
    id))

(define (alloc-prop-id!)
  (let ((id *next-prop-id*))
    (set! *next-prop-id* (+ id 1))
    id))

(define (alloc-param-id!)
  (let ((id *next-param-id*))
    (set! *next-param-id* (+ id 1))
    id))

;; ===================================================================
;; SQL emission
;; ===================================================================

(define *sql-output* '())

(define (emit! sql)
  (set! *sql-output* (cons sql *sql-output*)))

(define (emit-module! name description)
  (let ((existing (lookup-module-id name)))
    (if existing existing
        (let ((id (alloc-module-id! name)))
          (emit! (string-append
                  "INSERT INTO module (id, name, is_type, description) VALUES ("
                  (number->string id) ", "
                  (sql-str name) ", false, "
                  (sql-str description) ");"))
          id))))

(define (emit-description! mod-id abstraction language notes)
  (let ((id (alloc-desc-id!)))
    (emit! (string-append
            "INSERT INTO description (id, module_id, abstraction, language, notes) VALUES ("
            (number->string id) ", "
            (number->string mod-id) ", "
            (sql-str abstraction) ", "
            (sql-str language) ", "
            (sql-str notes) ");"))
    id))

(define (emit-instantiates! parent-id child-id inst-name)
  (emit! (string-append
          "INSERT INTO instantiates (parent_id, child_id, instance_name) VALUES ("
          (number->string parent-id) ", "
          (number->string child-id) ", "
          (sql-str inst-name) ");")))

(define (emit-instance-parameter! parent-id child-id inst-name param-id value)
  (emit! (string-append
          "INSERT INTO instance_parameter (parent_id, child_id, instance_name, parameter_id, value) VALUES ("
          (number->string parent-id) ", "
          (number->string child-id) ", "
          (sql-str inst-name) ", "
          (number->string param-id) ", "
          (sql-str value) ");")))

(define (emit-module-parameter! mod-id name ptype)
  (let ((id (alloc-param-id!)))
    (emit! (string-append
            "INSERT INTO module_parameter (id, module_id, name, ptype) VALUES ("
            (number->string id) ", "
            (number->string mod-id) ", "
            (sql-str name) ", "
            (sql-str ptype) ");"))
    id))

(define (emit-property! mod-id prop-label kind statement)
  (let ((id (alloc-prop-id!)))
    (emit! (string-append
            "INSERT INTO property (id, prop_id, kind, module_id, statement) VALUES ("
            (number->string id) ", "
            (sql-str prop-label) ", "
            (sql-str kind) ", "
            (number->string mod-id) ", "
            (sql-str statement) ");"))
    id))

(define (emit-assumes! mod-id prop-id)
  (emit! (string-append
          "INSERT INTO assumes (module_id, property_id) VALUES ("
          (number->string mod-id) ", "
          (number->string prop-id) ");")))

(define (emit-guarantees! mod-id prop-id)
  (emit! (string-append
          "INSERT INTO guarantees (module_id, property_id) VALUES ("
          (number->string mod-id) ", "
          (number->string prop-id) ");")))

;; ===================================================================
;; Port signature formatting
;; ===================================================================

(define (format-port-sig ports)
  ;; ports = (ports (port "name" dir type) ...)
  (if (and (pair? ports) (eq? (sexp-tag ports) 'ports))
      (let loop ((ps (get-ports-items ports)) (acc '()))
        (if (null? ps)
            (apply string-append (reverse acc))
            (let* ((p (car ps))
                   (name (get-port-name p))
                   (dir (get-port-dir p))
                   (ty (get-port-type p))
                   (sep (if (null? acc) "" "; ")))
              (loop (cdr ps)
                    (cons (string-append sep name " : "
                                        (stringify dir) " " (stringify ty))
                          acc)))))
      ""))

;; ===================================================================
;; Process the cast3-file S-expression (pre-elaboration)
;; ===================================================================

(define (cdb-emit-cast3-file sexp)
  ;; Walks the raw cast3-file and emits module entries for interfaces,
  ;; plus assume/guarantee properties.
  (if (not (and (pair? sexp) (eq? (sexp-tag sexp) 'cast3-file)))
      (error "cdb-emit-cast3-file: expected (cast3-file ...)"))

  (for-each
   (lambda (decl)
     (if (pair? decl)
         (case (sexp-tag decl)
           ((interface)
            ;; (interface "Name" decl ...)
            (let* ((name (get-decl-name decl))
                   (mod-id (emit-module! name (string-append "interface " name))))
              ;; Scan for assume/guarantee/invariant
              (for-each
               (lambda (d)
                 (if (pair? d)
                     (case (sexp-tag d)
                       ((assume)
                        (let ((pid (emit-property! mod-id
                                     (string-append name "_" (get-contract-label d))
                                     "assumption" (get-contract-stmt d))))
                          (emit-assumes! mod-id pid)))
                       ((guarantee)
                        (let ((pid (emit-property! mod-id
                                     (string-append name "_" (get-contract-label d))
                                     "guarantee" (get-contract-stmt d))))
                          (emit-guarantees! mod-id pid)))
                       ((invariant)
                        (emit-property! mod-id
                          (string-append name "_" (get-contract-label d))
                          "invariant" (get-contract-stmt d)))
                       (else #f))))
               (get-iface-body decl))))

           ((generic-interface)
            ;; (generic-interface "Name" (params ...) decl ...)
            (let* ((name (get-decl-name decl))
                   (mod-id (emit-module! name (string-append "generic interface " name))))
              ;; Emit module_parameter entries
              (let ((params (get-generic-params decl)))
                (if (and (pair? params) (eq? (sexp-tag params) 'params))
                    (for-each
                     (lambda (p)
                       (if (pair? p)
                           (let ((pname (get-param-name p))
                                 (ptype (case (sexp-tag p)
                                          ((param-nat) "integer")
                                          ((param-int) "integer")
                                          ((param-bool) "boolean")
                                          ((param-interface) "string")
                                          (else "string"))))
                             (emit-module-parameter! mod-id pname ptype))))
                     (get-params-items params))))))

           ((module)
            ;; (module "Name" (exports ...) decl ...)
            (let* ((name (get-decl-name decl))
                   (mod-id (emit-module! name (string-append "module " name))))
              mod-id))

           ((generic-module)
            (let* ((name (get-decl-name decl))
                   (mod-id (emit-module! name (string-append "generic module " name))))
              mod-id))

           ((interface-inst)
            ;; (interface-inst "Name" "Generic" (actuals ...))
            (let* ((name (get-decl-name decl))
                   (mod-id (emit-module! name
                             (string-append "instantiation of "
                                            (get-iface-inst-generic decl)))))
              mod-id))
           (else #f))))
   (get-cast3-file-decls sexp)))

;; ===================================================================
;; Process the flat-design (post-elaboration)
;; ===================================================================

(define (cdb-emit-flat design)
  ;; (flat-design (process "ModName" "TypeName" (ports ...) block ...) ...)
  (if (not (and (pair? design) (eq? (sexp-tag design) 'flat-design)))
      (error "cdb-emit-flat: expected (flat-design ...)"))

  (for-each
   (lambda (proc)
     (if (and (pair? proc) (eq? (sexp-tag proc) 'process))
         (let* ((mod-name (get-process-mod-name proc))
                (type-name (get-process-type-name proc))
                (port-info (get-process-ports-node proc))
                (blocks (get-process-blocks proc))
                (mod-id (or (lookup-module-id mod-name)
                            (emit-module! mod-name
                              (string-append "module " mod-name)))))

           ;; Emit description for the process (behavioral level)
           (let ((desc-id (emit-description! mod-id "behavioral" "CHP"
                            (format-port-sig port-info))))
             ;; Also emit a spec-level description for the port signature
             (emit-description! mod-id "spec" "CAST-3"
               (string-append "process " mod-name "." type-name
                              " ports: " (format-port-sig port-info))))

           ;; Process subcells blocks for instantiation edges
           (for-each
            (lambda (block)
              (if (and (pair? block) (eq? (sexp-tag block) 'subcells))
                  (for-each
                   (lambda (stmt)
                     (if (pair? stmt)
                         (case (sexp-tag stmt)
                           ((instance)
                            ;; (instance "name" type (actuals ...) (bindings ...))
                            (let* ((inst-name (get-instance-name stmt))
                                   (inst-type (get-instance-type-expr stmt))
                                   ;; Extract the child module name from the type
                                   (child-name
                                    (cond
                                     ((and (pair? inst-type)
                                           (eq? (sexp-tag inst-type) 'qualified-type))
                                      (get-qualified-type-module inst-type))
                                     ((string? inst-type) inst-type)
                                     (else (stringify inst-type))))
                                   (child-id (or (lookup-module-id child-name)
                                                 (emit-module! child-name
                                                   (string-append "subcell type " child-name)))))
                              (emit-instantiates! mod-id child-id inst-name)
                              ;; Emit instance parameters from actuals
                              (let ((actuals (get-instance-actuals stmt)))
                                (if (and (pair? actuals)
                                         (eq? (sexp-tag actuals) 'actuals))
                                    (let loop ((args (get-actuals-exprs actuals)) (idx 1))
                                      (if (not (null? args))
                                          (begin
                                            (emit-instance-parameter!
                                             mod-id child-id inst-name
                                             idx (stringify (car args)))
                                            (loop (cdr args) (+ idx 1)))))))))

                           ((chan-decl) #f)  ;; channels are internal wiring
                           ((elab-loop) #f)  ;; expanded by elaborator
                           (else #f))))
                   (get-subcells-items block))))
            blocks))))
   (get-design-items design)))

;; ===================================================================
;; Combined driver: reads cast3-file sexp, elaborates, emits SQL
;; ===================================================================

(define (cdb-emit-file input-file)
  (reset-ids!)
  (set! *sql-output* '())
  (let ((sexp (call-with-input-file input-file
                (lambda (p) (read p)))))

    (emit! "-- CDB-3 SQL generated from CAST-3 source")
    (emit! "-- Input: " )
    (emit! "BEGIN;")
    (emit! "")

    ;; Pass 1: Process the raw cast3-file for interfaces and modules
    (cdb-emit-cast3-file sexp)

    ;; Pass 2: If elaboration is available, process flat-design
    ;; For now, we emit from the raw sexp only.
    ;; To add elaboration: (cdb-emit-flat (elaborate sexp))

    (emit! "")
    (emit! "COMMIT;")

    ;; Print all SQL
    (for-each
     (lambda (line)
       (display line)
       (newline))
     (reverse *sql-output*))))

;; Direct flat-design driver
(define (cdb-emit-flat-design design)
  (reset-ids!)
  (set! *sql-output* '())

  (emit! "-- CDB-3 SQL from elaborated flat-design")
  (emit! "BEGIN;")
  (emit! "")

  (cdb-emit-flat design)

  (emit! "")
  (emit! "COMMIT;")

  (for-each
   (lambda (line)
     (display line)
     (newline))
   (reverse *sql-output*)))

;; ===================================================================
;; Full pipeline: parse sexp + elaborate + emit
;; ===================================================================

(define (cdb-emit-full input-file)
  (reset-ids!)
  (set! *sql-output* '())
  (let ((sexp (call-with-input-file input-file
                (lambda (p) (read p)))))

    (emit! "-- CDB-3 SQL generated from CAST-3 source (full pipeline)")
    (emit! "BEGIN;")
    (emit! "")

    ;; Pass 1: raw interfaces/modules for module entries and properties
    (cdb-emit-cast3-file sexp)
    (emit! "")

    ;; Pass 2: elaborate and emit subcell structure
    ;; Requires: types.scm, env.scm, generics.scm, elaborate.scm loaded
    ;; Call cdb-emit-full only after loading those files.
    (let ((flat (elaborate sexp)))
      (cdb-emit-flat flat))

    (emit! "")
    (emit! "COMMIT;")

    (for-each
     (lambda (line)
       (display line)
       (newline))
     (reverse *sql-output*))))

;; ===================================================================
;; JSON manifest emission (Phase 2: auto-populate)
;;
;; Writes a .cdb.json manifest that cast3-check can read.
;; Contains: modules (E1), ports (E2), composition (R1), trust.
;; ===================================================================

(define (json-escape str)
  (let loop ((i 0) (acc '()))
    (if (>= i (string-length str))
        (list->string (reverse acc))
        (let ((c (string-ref str i)))
          (cond
           ((char=? c #\") (loop (+ i 1) (cons #\" (cons #\\ acc))))
           ((char=? c #\\) (loop (+ i 1) (cons #\\ (cons #\\ acc))))
           ((char=? c #\newline) (loop (+ i 1) (cons #\n (cons #\\ acc))))
           (else (loop (+ i 1) (cons c acc))))))))

(define (json-str val)
  (if (not val) "null"
      (string-append "\"" (json-escape (if (string? val) val
                                           (stringify val)))
                     "\"")))

(define (format-type-short texpr)
  ;; Produce compact type string: "nat[32]", "bits[8]", "bool", etc.
  (cond
   ((not (pair? texpr)) (stringify texpr))
   ((eq? (sexp-tag texpr) 'nat-type)
    (let ((lo (get-range-type-lo texpr)) (hi (get-range-type-hi texpr)))
      (if (= lo 0)
          ;; Check if hi = 2^w - 1 for some w
          (let check-pow ((w 1))
            (cond
             ((> (expt 2 w) (+ hi 1))
              ;; Not a power of 2 range
              (string-append "nat[" (number->string lo) ".." (number->string hi) "]"))
             ((= (expt 2 w) (+ hi 1))
              (string-append "nat[" (number->string w) "]"))
             (else (check-pow (+ w 1)))))
          (string-append "nat[" (number->string lo) ".." (number->string hi) "]"))))
   ((eq? (sexp-tag texpr) 'bits-type)
    (string-append "bits[" (number->string (get-type-param texpr)) "]"))
   ((eq? (sexp-tag texpr) 'int-type)
    (string-append "int[" (number->string (get-type-param texpr)) "]"))
   ((eq? (sexp-tag texpr) 'bool-type) "bool")
   ((eq? (sexp-tag texpr) 'nat-sugar-type)
    (string-append "nat[" (stringify (get-type-param texpr)) "]"))
   ((eq? (sexp-tag texpr) 'channel-type)
    (string-append "channel(" (format-type-short (get-channel-type-inner texpr)) ")"))
   ((eq? (sexp-tag texpr) 'enum-type)
    (string-append "{" (let loop ((ms (get-enum-values texpr)) (s ""))
                         (if (null? ms) s
                             (loop (cdr ms) (string-append s (if (string=? s "") "" ",")
                                                           (stringify (car ms)))))) "}"))
   ((eq? (sexp-tag texpr) 'process-type)
    "process")
   (else (stringify texpr))))

(define (format-port-json p)
  ;; p = (port "name" dir type-expr)
  (let ((name (get-port-name p))
        (dir (get-port-dir p))
        (ty (get-port-type p)))
    (string-append "{\"name\":" (json-str name)
                   ",\"dir\":\"" (stringify dir) "\""
                   ",\"type\":" (json-str (format-type-short ty)) "}")))

(define (cdb-collect-flat design)
  ;; Walk flat-design and collect structured data for JSON.
  ;; Returns list of module records: (mod-name type-name ports subcells)
  ;; where ports = list of (name dir type-str)
  ;; and subcells = list of (inst-name child-mod-name)
  (if (not (and (pair? design) (eq? (sexp-tag design) 'flat-design)))
      '()
      (let loop ((procs (get-design-items design)) (acc '()))
        (if (null? procs) (reverse acc)
            (let ((proc (car procs)))
              (if (and (pair? proc) (eq? (sexp-tag proc) 'process))
                  (let* ((mod-name (get-process-mod-name proc))
                         (type-name (get-process-type-name proc))
                         (port-info (get-process-ports-node proc))
                         (blocks (get-process-blocks proc))
                         ;; Collect ports
                         (ports
                          (if (and (pair? port-info)
                                   (eq? (sexp-tag port-info) 'ports))
                              (map (lambda (p)
                                     (list (get-port-name p)
                                           (get-port-dir p)
                                           (get-port-type p)))
                                   (get-ports-items port-info))
                              '()))
                         ;; Collect subcells
                         (subcells
                          (apply append
                           (map (lambda (block)
                                  (if (and (pair? block)
                                           (eq? (sexp-tag block) 'subcells))
                                      (let sub-loop ((stmts (get-subcells-items block))
                                                     (sa '()))
                                        (if (null? stmts) (reverse sa)
                                            (let ((stmt (car stmts)))
                                              (if (and (pair? stmt)
                                                       (eq? (sexp-tag stmt) 'instance))
                                                  (let* ((inst-name (get-instance-name stmt))
                                                         (inst-type (get-instance-type-expr stmt))
                                                         (child-name
                                                          (cond
                                                           ((and (pair? inst-type)
                                                                 (eq? (sexp-tag inst-type)
                                                                      'qualified-type))
                                                            (get-qualified-type-module inst-type))
                                                           ((and (pair? inst-type)
                                                                 (eq? (sexp-tag inst-type)
                                                                      'process-type))
                                                            (format-port-sig inst-type))
                                                           ((string? inst-type) inst-type)
                                                           (else (stringify inst-type)))))
                                                    (sub-loop (cdr stmts)
                                                              (cons (list inst-name child-name) sa)))
                                                  (sub-loop (cdr stmts) sa)))))
                                      '()))
                                blocks)))
                         ;; Detect block types present
                         (has-chp (any (lambda (b)
                                         (and (pair? b) (eq? (sexp-tag b) 'chp)))
                                       blocks))
                         (has-subcells (any (lambda (b)
                                             (and (pair? b) (eq? (sexp-tag b) 'subcells)))
                                           blocks))
                         (has-prs (any (lambda (b)
                                         (and (pair? b) (eq? (sexp-tag b) 'prs)))
                                       blocks)))
                    (loop (cdr procs)
                          (cons (list mod-name type-name ports subcells
                                      has-chp has-subcells has-prs) acc)))
                  (loop (cdr procs) acc)))))))

;; Helper: any? predicate
(define (any pred lst)
  (cond ((null? lst) #f)
        ((pred (car lst)) #t)
        (else (any pred (cdr lst)))))

(define (json-line port indent text)
  ;; Write text with indent, followed by newline
  (display indent port)
  (display text port)
  (newline port))

(define (cdb-emit-json-to-port design source-file port)
  ;; Emit JSON manifest to a port.
  ;; design = elaborated flat-design sexp
  ;; source-file = original .cast3 file path (for metadata)
  (let ((modules (cdb-collect-flat design)))
    (json-line port "" "{")
    (json-line port "  " (string-append "\"version\": 2,"))
    (json-line port "  " (string-append "\"source\": " (json-str source-file) ","))
    (json-line port "  " "\"modules\": [")

    (let mod-loop ((ms modules) (first #t))
      (if (not (null? ms))
          (let* ((m (car ms))
                 (mod-name (get-modrec-name m))
                 (type-name (get-modrec-type m))
                 (ports (get-modrec-ports m))
                 (subcells (get-modrec-subcells m))
                 (has-chp (list-ref m 4))
                 (has-subcells (list-ref m 5))
                 (has-prs (list-ref m 6)))
            (if (not first)
                (begin (display "," port) (newline port)))
            (json-line port "    " "{")
            (json-line port "      " (string-append "\"name\": " (json-str mod-name) ","))
            (json-line port "      " (string-append "\"type\": " (json-str type-name) ","))

            ;; Ports
            (display "      \"ports\": [" port)
            (let p-loop ((ps ports) (pfirst #t))
              (if (not (null? ps))
                  (let* ((p (car ps))
                         (pname (get-port-tuple-name p))
                         (pdir (get-port-tuple-dir p))
                         (pty (get-port-tuple-type p)))
                    (if (not pfirst) (display ", " port))
                    (display (string-append "{\"name\":" (json-str pname)
                                           ",\"dir\":\"" (stringify pdir) "\""
                                           ",\"type\":" (json-str (format-type-short pty))
                                           "}") port)
                    (p-loop (cdr ps) #f))))
            (display "]," port)
            (newline port)

            ;; Subcells (composition graph R1)
            (display "      \"subcells\": [" port)
            (let s-loop ((ss subcells) (sfirst #t))
              (if (not (null? ss))
                  (let* ((s (car ss))
                         (iname (get-subcell-tuple-inst s))
                         (cmod (get-subcell-tuple-child s)))
                    (if (not sfirst) (display ", " port))
                    (display (string-append "{\"instance\":" (json-str iname)
                                           ",\"module\":" (json-str cmod)
                                           "}") port)
                    (s-loop (cdr ss) #f))))
            (display "]," port)
            (newline port)

            ;; Block types
            (display "      \"blocks\": [" port)
            (let ((bs '()))
              (if has-chp (set! bs (cons "\"chp\"" bs)))
              (if has-subcells (set! bs (cons "\"subcells\"" bs)))
              (if has-prs (set! bs (cons "\"prs\"" bs)))
              (display (apply string-append
                              (let comma-loop ((items (reverse bs)) (cfirst #t) (out '()))
                                (if (null? items) (reverse out)
                                    (comma-loop (cdr items) #f
                                                (cons (string-append
                                                       (if cfirst "" ", ")
                                                       (car items)) out))))) port))
            (display "]" port)
            (newline port)

            (display "    }" port)
            (mod-loop (cdr ms) #f))))

    (newline port)
    (json-line port "  " "]")
    (display "}" port)
    (newline port)))

(define (cdb-emit-json-file design source-file output-file)
  ;; Write JSON manifest to a file
  (call-with-output-file output-file
    (lambda (p)
      (cdb-emit-json-to-port design source-file p)))
  (display (string-append "CDB: wrote " output-file))
  (newline))

(define (cdb-emit-json-full input-sexp-file source-file output-file)
  ;; Full pipeline: read sexp, elaborate, write JSON manifest
  ;; Requires: types.scm, env.scm, generics.scm, elaborate.scm loaded
  (let* ((sexp (call-with-input-file input-sexp-file
                 (lambda (p) (read p))))
         (flat (elaborate sexp)))
    (cdb-emit-json-file flat source-file output-file)))
