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
  (if (and (pair? ports) (eq? (car ports) 'ports))
      (let loop ((ps (cdr ports)) (acc '()))
        (if (null? ps)
            (apply string-append (reverse acc))
            (let* ((p (car ps))
                   (name (cadr p))
                   (dir (caddr p))
                   (ty (cadddr p))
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
  (if (not (and (pair? sexp) (eq? (car sexp) 'cast3-file)))
      (error "cdb-emit-cast3-file: expected (cast3-file ...)"))

  (for-each
   (lambda (decl)
     (if (pair? decl)
         (case (car decl)
           ((interface)
            ;; (interface "Name" decl ...)
            (let* ((name (cadr decl))
                   (mod-id (emit-module! name (string-append "interface " name))))
              ;; Scan for assume/guarantee/invariant
              (for-each
               (lambda (d)
                 (if (pair? d)
                     (case (car d)
                       ((assume)
                        (let ((pid (emit-property! mod-id
                                     (string-append name "_" (cadr d))
                                     "assumption" (caddr d))))
                          (emit-assumes! mod-id pid)))
                       ((guarantee)
                        (let ((pid (emit-property! mod-id
                                     (string-append name "_" (cadr d))
                                     "guarantee" (caddr d))))
                          (emit-guarantees! mod-id pid)))
                       ((invariant)
                        (emit-property! mod-id
                          (string-append name "_" (cadr d))
                          "invariant" (caddr d)))
                       (else #f))))
               (cddr decl))))

           ((generic-interface)
            ;; (generic-interface "Name" (params ...) decl ...)
            (let* ((name (cadr decl))
                   (mod-id (emit-module! name (string-append "generic interface " name))))
              ;; Emit module_parameter entries
              (let ((params (caddr decl)))
                (if (and (pair? params) (eq? (car params) 'params))
                    (for-each
                     (lambda (p)
                       (if (pair? p)
                           (let ((pname (cadr p))
                                 (ptype (case (car p)
                                          ((param-nat) "integer")
                                          ((param-int) "integer")
                                          ((param-bool) "boolean")
                                          ((param-interface) "string")
                                          (else "string"))))
                             (emit-module-parameter! mod-id pname ptype))))
                     (cdr params))))))

           ((module module-extends)
            ;; (module "Name" (exports ...) decl ...)
            (let* ((name (cadr decl))
                   (mod-id (emit-module! name (string-append "module " name))))
              mod-id))

           ((generic-module)
            (let* ((name (cadr decl))
                   (mod-id (emit-module! name (string-append "generic module " name))))
              mod-id))

           ((interface-inst)
            ;; (interface-inst "Name" "Generic" (actuals ...))
            (let* ((name (cadr decl))
                   (mod-id (emit-module! name
                             (string-append "instantiation of " (caddr decl)))))
              mod-id))
           (else #f))))
   (cdr sexp)))

;; ===================================================================
;; Process the flat-design (post-elaboration)
;; ===================================================================

(define (cdb-emit-flat design)
  ;; (flat-design (process "ModName" "TypeName" (ports ...) block ...) ...)
  (if (not (and (pair? design) (eq? (car design) 'flat-design)))
      (error "cdb-emit-flat: expected (flat-design ...)"))

  (for-each
   (lambda (proc)
     (if (and (pair? proc) (eq? (car proc) 'process))
         (let* ((mod-name (cadr proc))
                (type-name (caddr proc))
                (port-info (cadddr proc))
                (blocks (cddddr proc))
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
              (if (and (pair? block) (eq? (car block) 'subcells))
                  (for-each
                   (lambda (stmt)
                     (if (pair? stmt)
                         (case (car stmt)
                           ((instance)
                            ;; (instance "name" type (actuals ...) (bindings ...))
                            (let* ((inst-name (cadr stmt))
                                   (inst-type (caddr stmt))
                                   ;; Extract the child module name from the type
                                   (child-name
                                    (cond
                                     ((and (pair? inst-type)
                                           (eq? (car inst-type) 'qualified-type))
                                      (cadr inst-type))  ;; "Stage" from (qualified-type "Stage" "T")
                                     ((string? inst-type) inst-type)
                                     (else (stringify inst-type))))
                                   (child-id (or (lookup-module-id child-name)
                                                 (emit-module! child-name
                                                   (string-append "subcell type " child-name)))))
                              (emit-instantiates! mod-id child-id inst-name)
                              ;; Emit instance parameters from actuals
                              (let ((actuals (cadddr stmt)))
                                (if (and (pair? actuals)
                                         (eq? (car actuals) 'actuals))
                                    (let loop ((args (cdr actuals)) (idx 1))
                                      (if (not (null? args))
                                          (begin
                                            (emit-instance-parameter!
                                             mod-id child-id inst-name
                                             idx (stringify (car args)))
                                            (loop (cdr args) (+ idx 1)))))))))

                           ((chan-decl) #f)  ;; channels are internal wiring
                           ((elab-loop) #f)  ;; expanded by elaborator
                           (else #f))))
                   (cdr block))))
            blocks))))
   (cdr design)))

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
   ((eq? (car texpr) 'nat-type)
    (let ((lo (cadr texpr)) (hi (caddr texpr)))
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
   ((eq? (car texpr) 'bits-type)
    (string-append "bits[" (number->string (cadr texpr)) "]"))
   ((eq? (car texpr) 'int-type)
    (string-append "int[" (number->string (cadr texpr)) "]"))
   ((eq? (car texpr) 'bool-type) "bool")
   ((eq? (car texpr) 'nat-sugar-type)
    (string-append "nat[" (stringify (cadr texpr)) "]"))
   ((eq? (car texpr) 'channel-type)
    (string-append "channel(" (format-type-short (cadr texpr)) ")"))
   ((eq? (car texpr) 'enum-type)
    (string-append "{" (let loop ((ms (cdr texpr)) (s ""))
                         (if (null? ms) s
                             (loop (cdr ms) (string-append s (if (string=? s "") "" ",")
                                                           (stringify (car ms)))))) "}"))
   ((eq? (car texpr) 'branded-type)
    (string-append "branded " (format-type-short (cadr texpr))))
   ((eq? (car texpr) 'process-type)
    "process")
   (else (stringify texpr))))

(define (format-port-json p)
  ;; p = (port "name" dir type-expr)
  (let ((name (cadr p))
        (dir (caddr p))
        (ty (cadddr p)))
    (string-append "{\"name\":" (json-str name)
                   ",\"dir\":\"" (stringify dir) "\""
                   ",\"type\":" (json-str (format-type-short ty)) "}")))

(define (cdb-collect-flat design)
  ;; Walk flat-design and collect structured data for JSON.
  ;; Returns list of module records: (mod-name type-name ports subcells)
  ;; where ports = list of (name dir type-str)
  ;; and subcells = list of (inst-name child-mod-name)
  (if (not (and (pair? design) (eq? (car design) 'flat-design)))
      '()
      (let loop ((procs (cdr design)) (acc '()))
        (if (null? procs) (reverse acc)
            (let ((proc (car procs)))
              (if (and (pair? proc) (eq? (car proc) 'process))
                  (let* ((mod-name (cadr proc))
                         (type-name (caddr proc))
                         (port-info (cadddr proc))
                         (blocks (cddddr proc))
                         ;; Collect ports
                         (ports
                          (if (and (pair? port-info) (eq? (car port-info) 'ports))
                              (map (lambda (p)
                                     (list (cadr p) (caddr p) (cadddr p)))
                                   (cdr port-info))
                              '()))
                         ;; Collect subcells
                         (subcells
                          (apply append
                           (map (lambda (block)
                                  (if (and (pair? block) (eq? (car block) 'subcells))
                                      (let sub-loop ((stmts (cdr block)) (sa '()))
                                        (if (null? stmts) (reverse sa)
                                            (let ((stmt (car stmts)))
                                              (if (and (pair? stmt) (eq? (car stmt) 'instance))
                                                  (let* ((inst-name (cadr stmt))
                                                         (inst-type (caddr stmt))
                                                         (child-name
                                                          (cond
                                                           ((and (pair? inst-type)
                                                                 (eq? (car inst-type) 'qualified-type))
                                                            (cadr inst-type))
                                                           ((and (pair? inst-type)
                                                                 (eq? (car inst-type) 'process-type))
                                                            (format-port-sig inst-type))
                                                           ((string? inst-type) inst-type)
                                                           (else (stringify inst-type)))))
                                                    (sub-loop (cdr stmts) (cons (list inst-name child-name) sa)))
                                                  (sub-loop (cdr stmts) sa)))))
                                      '()))
                                blocks)))
                         ;; Detect block types present
                         (has-chp (any (lambda (b) (and (pair? b) (eq? (car b) 'chp))) blocks))
                         (has-subcells (any (lambda (b) (and (pair? b) (eq? (car b) 'subcells))) blocks))
                         (has-prs (any (lambda (b) (and (pair? b) (eq? (car b) 'prs))) blocks)))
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
                 (mod-name (car m))
                 (type-name (cadr m))
                 (ports (caddr m))
                 (subcells (cadddr m))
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
                         (pname (car p))
                         (pdir (cadr p))
                         (pty (caddr p)))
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
                         (iname (car s))
                         (cmod (cadr s)))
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
