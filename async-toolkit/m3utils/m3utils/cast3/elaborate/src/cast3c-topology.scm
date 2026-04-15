;; cast3c-topology.scm — Multi-process topology emission for CHP-3
;;
;; From the flat-design's process instances and channel declarations,
;; emit the top-level M3 driver module that:
;;   1. Creates channel instances (type inferred from data width)
;;   2. Creates process instances (calls Build for each)
;;   3. Binds ports to channels
;;   4. Handles strap ports (constants in the Frame)
;;   5. Starts the scheduler
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Extract topology from parsed CHP-3 top-level module
;; ===================================================================

;; A top-level module (e.g., MiniMIPS) contains:
;;   (subcells
;;     (chan-decl "name" (channel-type type))
;;     ...
;;     (new-instance "name" (qualified-type "Mod" "T") (bindings port...))
;;     ...)

(define (cast3c-extract-channels sexp)
  ;; Returns list of (name width) pairs.
  (define channels '())
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'chan-decl)
       (let* ((name (cadr node))
              (chan-type (caddr node))
              ;; Extract width from (channel-type (bits-type (int-lit W)))
              (width (cast3c-extract-chan-width chan-type)))
         (set! channels (cons (list name width) channels))))
      (else
       (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
  (walk sexp)
  (reverse channels))

(define (cast3c-extract-chan-width chan-type)
  ;; (channel-type (bits-type (int-lit 32))) → 32
  (cond
    ((not (pair? chan-type)) 32)
    ((eq? (car chan-type) 'channel-type)
     (if (and (pair? (cadr chan-type))
              (eq? (car (cadr chan-type)) 'bits-type)
              (pair? (cadr (cadr chan-type)))
              (eq? (car (cadr (cadr chan-type))) 'int-lit))
         (cadr (cadr (cadr chan-type)))
         32))
    (else 32)))

(define (cast3c-extract-instances sexp)
  ;; Returns list of (inst-name module-name (port-bindings...))
  (define instances '())
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'new-instance)
       (let* ((inst-name (cadr node))
              (mod-type (caddr node))
              ;; Extract module name from (qualified-type "Mod" "T")
              (mod-name (if (and (pair? mod-type)
                                (eq? (car mod-type) 'qualified-type))
                            (cadr mod-type)
                            (if (string? mod-type) mod-type "Unknown")))
              ;; Extract bindings
              (bindings-node (if (> (length node) 3) (cadddr node) '()))
              (bindings (if (and (pair? bindings-node)
                                (eq? (car bindings-node) 'bindings))
                            (map (lambda (b)
                                   (if (and (pair? b) (eq? (car b) 'ident))
                                       (cadr b)
                                       (if (string? b) b "?")))
                                 (cdr bindings-node))
                            '())))
         (set! instances (cons (list inst-name mod-name bindings) instances))))
      (else
       (for-each (lambda (c) (if (pair? c) (walk c))) (cdr node)))))
  (walk sexp)
  (reverse instances))


;; ===================================================================
;; 2. Emit M3 top-level driver module
;; ===================================================================

;; Generates the main module that wires everything together.
;;
;; MODULE MipsPipelineMain;
;; IMPORT CspCompiledScheduler1 AS Scheduler;
;; IMPORT UInt32Chan, Fetch, Decode, ...;
;; VAR
;;   fd_pc := UInt32Chan.New(1);
;;   ...
;;   fetch_fr := Fetch.Build("fetch", fd_pc, fd_instr, ...);
;;   ...
;; BEGIN
;;   Scheduler.Run();
;; END MipsPipelineMain.

(define (cast3c-emit-topology top-name channels instances)
  (let* (;; Collect all unique channel widths for imports
         (widths (delete-duplicates (map cadr channels)))
         ;; Collect all module names for imports
         (mod-names (delete-duplicates (map cadr instances)))
         ;; Build channel type names
         (chan-type-name (lambda (w)
                          (string-append "UInt" (number->string w) "Chan")))
         ;; Build imports
         (imports
          (string-append
           "IMPORT CspCompiledScheduler1 AS Scheduler;\n"
           "IMPORT CspSim;\n"
           (apply string-append
                  (map (lambda (w)
                         (string-append "IMPORT " (chan-type-name w) ";\n"))
                       widths))
           (apply string-append
                  (map (lambda (m)
                         (string-append "IMPORT " m ";\n"))
                       mod-names))))
         ;; Build channel declarations
         (chan-decls
          (apply string-append
                 (map (lambda (ch)
                        (let ((name (car ch))
                              (width (cadr ch)))
                          (string-append "  " name " := "
                                         (chan-type-name width) ".New(1);\n")))
                      channels)))
         ;; Build process instances
         (inst-decls
          (apply string-append
                 (map (lambda (inst)
                        (let ((iname (car inst))
                              (mname (cadr inst))
                              (bindings (caddr inst)))
                          (string-append
                           "  " iname "_fr := " mname ".Build(\""
                           iname "\""
                           (if (null? bindings) ""
                               (string-append ", "
                                              (cast3c-join-strings bindings ", ")))
                           ");\n")))
                      instances))))
    ;; Assemble the module
    (string-append
     "MODULE " top-name "Main;\n"
     imports
     "VAR\n"
     chan-decls
     inst-decls
     "BEGIN\n"
     "  Scheduler.Run();\n"
     "END " top-name "Main.\n")))


;; Helper: delete duplicates from a list
(define (delete-duplicates lst)
  (cond
    ((null? lst) '())
    ((member (car lst) (cdr lst)) (delete-duplicates (cdr lst)))
    (else (cons (car lst) (delete-duplicates (cdr lst))))))


;; ===================================================================
;; 3. Emit m3makefile
;; ===================================================================

(define (cast3c-emit-m3makefile top-name mod-names chan-widths)
  (string-append
   "% m3makefile generated by cast3c\n"
   "import(\"cspsimlib\")\n"
   (apply string-append
          (map (lambda (m)
                 (string-append "Module(\"" m "\")\n"))
               mod-names))
   "Module(\"" top-name "Main\")\n"
   "program(\"" top-name "\")\n"))


;; ===================================================================
;; 4. Top-level: compile a multi-process design
;; ===================================================================

(define (cast3c-compile-topology! sexp)
  ;; sexp: parsed (cast3-file ...) for the top-level module
  (let* ((channels (cast3c-extract-channels sexp))
         (instances (cast3c-extract-instances sexp))
         (top-name (cast3c-find-module-name sexp)))
    (display (string-append "cast3c-topology: " top-name " with "
                            (number->string (length channels)) " channels, "
                            (number->string (length instances)) " instances"))
    (newline)
    (let ((m3-code (cast3c-emit-topology top-name channels instances)))
      (display m3-code)
      m3-code)))

(define (cast3c-find-module-name sexp)
  (cond
    ((not (pair? sexp)) "Main")
    ((eq? (car sexp) 'module) (cadr sexp))
    (else (let loop ((children (cdr sexp)))
            (if (null? children) "Main"
                (let ((r (cast3c-find-module-name (car children))))
                  (if (not (equal? r "Main")) r
                      (loop (cdr children)))))))))


(display "cast3c-topology.scm loaded.")
(newline)
