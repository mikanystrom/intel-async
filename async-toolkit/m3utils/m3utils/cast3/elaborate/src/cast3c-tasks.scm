;; cast3c-tasks.scm — Task inlining for CHP-3
;;
;; CHP-3 tasks are the equivalent of FCSP functions: bounded control
;; flow, may access ports, inlined at compile time.
;;
;; This module reuses cspc's inline-evals from inline.scm with
;; minimal adaptation for CHP-3's S-expression node names.
;;
;; Key design point from the compiler architecture document:
;;   Task entry/exit do NOT add blocking points.  The non-blocking
;;   prefix of the inlined task body extends the current basic block.
;;   Block splits happen only at channel operations (send/recv/probe)
;;   inside the task body.  cspc's stmt-may-block? looks inside the
;;   inlined body to find the actual channel operations.
;;
;; The adapter has already mapped CHP-3 nodes to cspc format:
;;   - (call "taskname" args...) → (apply (id taskname) args...)
;;   - task bodies are converted by cast3c-convert-stmt
;;
;; What this module does:
;;   1. Identify task declarations (chp-task-def) in the CHP-3 source
;;   2. Register them in cspc's *the-func-tbl* as inlinable functions
;;   3. cspc's Pass 2 (inline-evals) then inlines them automatically
;;
;; The distinction between tasks and procedures:
;;   - Tasks: registered in func-tbl, inlined by Pass 2
;;   - Procedures: registered in func-tbl but marked non-inlinable,
;;     compiled to M3 PROCEDURE declarations by cast3c-procedures.scm
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Extract task declarations
;; ===================================================================

;; CHP-3 chp-task-def format:
;;   (chp-task-def "name"
;;     (formals (formal "param1" - type1) ...)
;;     return-type-or-void
;;     body-stmt)

(define (cast3c-extract-tasks sexp)
  ;; Walk the S-expression and collect all chp-task-def nodes.
  (define tasks '())
  (define (walk node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'chp-task-def)
       (let* ((name (cadr node))
              (formals-node (caddr node))
              (ret-type (cadddr node))
              (body (if (> (length node) 4) (list-ref node 4) '(skip))))
         (set! tasks (cons (list name formals-node ret-type body) tasks))))
      (else
       (for-each (lambda (child) (if (pair? child) (walk child)))
                 (cdr node)))))
  (walk sexp)
  (reverse tasks))


;; ===================================================================
;; 2. Register tasks in cspc's function table
;; ===================================================================

;; Register CHP-3 tasks as cspc functions.  cspc's inline-evals
;; will inline them during Pass 2.
;;
;; The function table entry format is:
;;   (function name (((decl (id param) type dir (init)))) ret-type body)
;;
;; cspc's get-function-name extracts (cadr entry) for lookup.

(define (cast3c-register-tasks! tasks)
  (for-each
   (lambda (task)
     (let* ((name (car task))
            (formals-node (cadr task))
            (formals (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
                         (cdr formals-node)
                         '()))
            ;; Convert formals to cspc parameter format
            (cspc-params
             (map (lambda (f)
                    (list (list 'decl (list 'id (string->symbol (cadr f)))
                                (cast3c-convert-type (cadddr f))
                                (case (caddr f)
                                  ((-) 'in) ((+) 'out) ((+-) 'inout)
                                  (else 'in))
                                '())))
                  formals))
            ;; Convert return type
            (cspc-ret (cast3c-convert-type (caddr task)))
            ;; Convert task body to cspc format
            (cspc-body (cast3c-convert-stmt (cadddr task)))
            ;; Build the function entry
            (func-entry (list 'function (string->symbol name)
                              cspc-params cspc-ret cspc-body)))
       ;; Add to the function list and table
       (set! *the-funcs* (cons func-entry *the-funcs*))
       ;; Also add to the hash table if available
       (if (and *the-func-tbl* (procedure? *the-func-tbl*))
           (*the-func-tbl* 'add-entry! (string->symbol name) func-entry))))
   tasks)
  'ok)


;; ===================================================================
;; 3. Determine task vs procedure from context
;; ===================================================================

;; In CHP-3, the distinction is:
;;   - func-def inside a module body = procedure (stack-based)
;;   - chp-task-def inside a chp body = task (inlinable)
;;
;; The adapter extracts both.  This function classifies:
;;   - Tasks go to cast3c-register-tasks! → inlined by Pass 2
;;   - Procedures go to cast3c-register-procedures! → compiled separately

(define (cast3c-classify-callables sexp)
  ;; Returns (tasks . procedures) pair
  (let ((tasks (cast3c-extract-tasks sexp))
        (procs (cast3c-extract-procedures sexp)))
    (cons tasks procs)))


(display "cast3c-tasks.scm loaded.")
(newline)
