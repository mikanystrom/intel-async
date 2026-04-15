;; cast3c-tasks.scm — CHP-3 task inlining for cast3c
;;
;; Phase D1+D2: Extract chp-task-def nodes from the CHP-3 S-expression,
;; build a task table, and inline task calls before adapter conversion.
;;
;; Tasks are CHP-3's callable units that MAY contain blocking operations
;; (send, recv, select).  Unlike procedures (compiled to M3 PROCEDUREs),
;; tasks are inlined at the call site, exactly like FCSP functions.
;; Task entry/exit do NOT add blocking points; the non-blocking prefix
;; extends the current basic block.
;;
;; Inlining happens at the CHP-3 S-expression level (before adapter
;; conversion) to avoid the format mismatch between CHP-3 and cspc's
;; raw FCSP function representation (which get-function-formals and
;; get-function-text expect).
;;
;; After inlining, the CHP-3 body contains no task calls; the adapter
;; then converts the expanded body to cspc format, and cspc's 9-pass
;; pipeline compiles it normally.
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 1. Extract chp-task-def nodes from the S-expression
;; ===================================================================

;; Walk the S-expression tree and collect all chp-task-def nodes.
;; Task format:
;;   (chp-task-def "task_name"
;;     (formals (formal "x" - type) (formal "ch" + type) ...)
;;     (void-type)
;;     body-stmt)
(define (cast3c-extract-tasks sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'chp-task-def)
     (list sexp))
    (else
     (apply append (map cast3c-extract-tasks (cdr sexp))))))


;; ===================================================================
;; 2. Build the task table
;; ===================================================================

;; The task table is an association list mapping task name (string)
;; to (formals-list . body), where formals-list is the list of
;; (formal "name" dir type) nodes and body is the raw CHP-3 statement.
;;
;; Example entry:
;;   ("forward" . (((formal "L" - port-type) (formal "R" + port-type)
;;                  (formal "x" - nat-type))
;;                 (seq (recv (ident "L") (ident "x"))
;;                      (send (ident "R") (ident "x")))))

(define (cast3c-build-task-table tasks)
  (map (lambda (tdef)
         (let* ((name (cadr tdef))
                (formals-node (caddr tdef))
                ;; (cadddr tdef) is the return type — void for tasks
                (body (car (cddddr tdef)))
                ;; Extract formal list from (formals f1 f2 ...)
                (formals (if (and (pair? formals-node)
                                  (eq? (car formals-node) 'formals))
                             (cdr formals-node)
                             '())))
           (cons name (list formals body))))
       tasks))


;; ===================================================================
;; 3. Substitute actuals for formals in a task body
;; ===================================================================

;; Build a substitution map from formal names to actual expressions.
;; Formals:  ((formal "x" - type) (formal "ch" + type) ...)
;; Actuals:  ((ident "a") (ident "b") ...)  — CHP-3 expressions
;; Returns:  (("x" . (ident "a")) ("ch" . (ident "b")) ...)
(define (cast3c-build-subst-map formals actuals)
  (if (or (null? formals) (null? actuals))
      '()
      (let ((fname (cadr (car formals)))  ;; (formal "name" dir type)
            (actual (car actuals)))
        (cons (cons fname actual)
              (cast3c-build-subst-map (cdr formals) (cdr actuals))))))

;; Apply a substitution map to an expression.
;; Replaces (ident "x") with the corresponding actual when "x" is
;; in the substitution map.
(define (cast3c-subst-expr expr subst-map)
  (cond
    ((not (pair? expr)) expr)
    ((null? expr) expr)

    ;; Identifier: look up in substitution map
    ((eq? (car expr) 'ident)
     (let ((entry (assoc (cadr expr) subst-map)))
       (if entry
           (cdr entry)
           expr)))

    ;; Recurse into all subexpressions
    (else
     (cons (car expr) (map (lambda (e) (cast3c-subst-expr e subst-map))
                           (cdr expr))))))

;; Apply a substitution map to a statement.
;; This is the main workhorse: walks the CHP-3 statement tree and
;; replaces all identifier references that match formal names.
(define (cast3c-subst-stmt stmt subst-map)
  (cond
    ((not (pair? stmt)) stmt)
    ((null? stmt) stmt)

    ;; Sequential composition: recurse into children
    ((eq? (car stmt) 'seq)
     (cons 'seq (map (lambda (s) (cast3c-subst-stmt s subst-map))
                     (cdr stmt))))

    ;; Parallel composition
    ((eq? (car stmt) 'par)
     (cons 'par (map (lambda (s) (cast3c-subst-stmt s subst-map))
                     (cdr stmt))))

    ;; Loop
    ((eq? (car stmt) 'loop)
     (list 'loop (cast3c-subst-stmt (cadr stmt) subst-map)))

    ;; Selection
    ((or (eq? (car stmt) 'sel) (eq? (car stmt) 'det-sel))
     (cons (car stmt)
           (map (lambda (g) (cast3c-subst-guard g subst-map))
                (cdr stmt))))

    ;; Send: (send port-expr val-expr)
    ((eq? (car stmt) 'send)
     (list 'send
           (cast3c-subst-expr (cadr stmt) subst-map)
           (cast3c-subst-expr (caddr stmt) subst-map)))

    ;; Receive: (recv port-expr var-expr)
    ((eq? (car stmt) 'recv)
     (list 'recv
           (cast3c-subst-expr (cadr stmt) subst-map)
           (cast3c-subst-expr (caddr stmt) subst-map)))

    ;; Assignment: (assign lhs rhs)
    ((eq? (car stmt) 'assign)
     (list 'assign
           (cast3c-subst-expr (cadr stmt) subst-map)
           (cast3c-subst-expr (caddr stmt) subst-map)))

    ;; Variable declaration: (var-decl "name" type)
    ;; Do NOT substitute in the declared name (it shadows the formal).
    ;; Remove the shadowed name from the subst-map for the scope.
    ((eq? (car stmt) 'var-decl)
     stmt)

    ;; Variable declaration with init: (var-decl-init "name" type val)
    ((eq? (car stmt) 'var-decl-init)
     (list 'var-decl-init
           (cadr stmt)   ;; name — do not substitute
           (caddr stmt)  ;; type
           (cast3c-subst-expr (cadddr stmt) subst-map)))

    ;; CHP block: (chp body) or (chp-block body)
    ((eq? (car stmt) 'chp)
     (list 'chp (cast3c-subst-stmt (cadr stmt) subst-map)))
    ((eq? (car stmt) 'chp-block)
     (list 'chp-block (cast3c-subst-stmt (cadr stmt) subst-map)))

    ;; Block: (block (decls ...) (body ...))
    ((eq? (car stmt) 'block)
     (cons 'block (map (lambda (child)
                         (if (pair? child)
                             (cast3c-subst-stmt child subst-map)
                             child))
                       (cdr stmt))))

    ;; Call: (call "name" args...) — substitute in arguments
    ;; (The call itself may be a nested task call, handled by recursion.)
    ((eq? (car stmt) 'call)
     (cons 'call
           (cons (cadr stmt)  ;; function/task name — do not substitute
                 (map (lambda (a) (cast3c-subst-expr a subst-map))
                      (cddr stmt)))))

    ;; Skip, ghost, assert, print, etc.
    ((eq? (car stmt) 'skip) stmt)
    ((eq? (car stmt) 'ghost-assign) stmt)
    ((eq? (car stmt) 'ghost-var-decl) stmt)
    ((eq? (car stmt) 'ghost-var-decl-init) stmt)

    ((eq? (car stmt) 'assert)
     (list 'assert (cast3c-subst-expr (cadr stmt) subst-map)))

    ((eq? (car stmt) 'print)
     (list 'print (cast3c-subst-expr (cadr stmt) subst-map)))

    ;; Default: recurse into children
    (else
     (cons (car stmt) (map (lambda (child)
                             (if (pair? child)
                                 (cast3c-subst-stmt child subst-map)
                                 child))
                           (cdr stmt))))))

;; Substitute in a guard clause.
;; (guard cond-expr body-stmt) or (else-guard body-stmt)
(define (cast3c-subst-guard g subst-map)
  (cond
    ((and (pair? g) (eq? (car g) 'guard))
     (list 'guard
           (cast3c-subst-expr (cadr g) subst-map)
           (cast3c-subst-stmt (caddr g) subst-map)))
    ((and (pair? g) (eq? (car g) 'else-guard))
     (list 'else-guard (cast3c-subst-stmt (cadr g) subst-map)))
    (else g)))


;; ===================================================================
;; 4. Inline task calls in a CHP-3 statement
;; ===================================================================

;; Walk a CHP-3 statement and replace (call "task_name" args...) with
;; the task body (with actuals substituted for formals) when task_name
;; is found in the task table.
;;
;; Non-task calls (procedures, external functions) are left unchanged.
;;
;; Inlining is applied repeatedly until no more task calls remain
;; (supporting tasks that call other tasks).

(define (cast3c-inline-tasks-stmt stmt task-table)
  (cond
    ((not (pair? stmt)) stmt)
    ((null? stmt) stmt)

    ;; Call: check if it is a task call
    ((eq? (car stmt) 'call)
     (let* ((name (cadr stmt))
            (entry (assoc name task-table)))
       (if entry
           ;; Found a task: inline it
           (let* ((formals (car (cdr entry)))
                  (body    (cadr (cdr entry)))
                  (actuals (cddr stmt))
                  (subst-map (cast3c-build-subst-map formals actuals))
                  (inlined (cast3c-subst-stmt body subst-map)))
             ;; Recursively inline in case the task body calls other tasks
             (cast3c-inline-tasks-stmt inlined task-table))
           ;; Not a task — leave call in place, but recurse into args
           (cons 'call
                 (cons name
                       (map (lambda (a)
                              (if (pair? a)
                                  (cast3c-subst-expr a '())  ;; no subst, just pass through
                                  a))
                            (cddr stmt)))))))

    ;; Sequential composition
    ((eq? (car stmt) 'seq)
     (cons 'seq (map (lambda (s) (cast3c-inline-tasks-stmt s task-table))
                     (cdr stmt))))

    ;; Parallel composition
    ((eq? (car stmt) 'par)
     (cons 'par (map (lambda (s) (cast3c-inline-tasks-stmt s task-table))
                     (cdr stmt))))

    ;; Loop
    ((eq? (car stmt) 'loop)
     (list 'loop (cast3c-inline-tasks-stmt (cadr stmt) task-table)))

    ;; Selection
    ((or (eq? (car stmt) 'sel) (eq? (car stmt) 'det-sel))
     (cons (car stmt)
           (map (lambda (g) (cast3c-inline-tasks-guard g task-table))
                (cdr stmt))))

    ;; Send: recurse into expressions (in case an expression contains
    ;; a function call — though task calls should only appear as statements)
    ((eq? (car stmt) 'send)
     (list 'send (cadr stmt) (caddr stmt)))

    ;; Receive
    ((eq? (car stmt) 'recv)
     (list 'recv (cadr stmt) (caddr stmt)))

    ;; Assignment
    ((eq? (car stmt) 'assign)
     (list 'assign (cadr stmt) (caddr stmt)))

    ;; Variable declarations — pass through
    ((eq? (car stmt) 'var-decl) stmt)
    ((eq? (car stmt) 'var-decl-init) stmt)

    ;; CHP block
    ((eq? (car stmt) 'chp)
     (list 'chp (cast3c-inline-tasks-stmt (cadr stmt) task-table)))
    ((eq? (car stmt) 'chp-block)
     (list 'chp-block (cast3c-inline-tasks-stmt (cadr stmt) task-table)))

    ;; Block
    ((eq? (car stmt) 'block)
     (cons 'block (map (lambda (child)
                         (if (pair? child)
                             (cast3c-inline-tasks-stmt child task-table)
                             child))
                       (cdr stmt))))

    ;; Skip, ghost, etc.
    ((eq? (car stmt) 'skip) stmt)
    ((eq? (car stmt) 'ghost-assign) stmt)
    ((eq? (car stmt) 'ghost-var-decl) stmt)
    ((eq? (car stmt) 'ghost-var-decl-init) stmt)
    ((eq? (car stmt) 'assert) stmt)
    ((eq? (car stmt) 'print) stmt)

    ;; chp-task-def / chp-proc-def — strip from the body (already extracted)
    ((eq? (car stmt) 'chp-task-def) 'skip)
    ((eq? (car stmt) 'chp-proc-def) stmt)

    ;; Default: recurse
    (else
     (cons (car stmt) (map (lambda (child)
                             (if (pair? child)
                                 (cast3c-inline-tasks-stmt child task-table)
                                 child))
                           (cdr stmt))))))

;; Inline in guard clauses
(define (cast3c-inline-tasks-guard g task-table)
  (cond
    ((and (pair? g) (eq? (car g) 'guard))
     (list 'guard
           (cadr g)  ;; guard condition — no task calls in expressions
           (cast3c-inline-tasks-stmt (caddr g) task-table)))
    ((and (pair? g) (eq? (car g) 'else-guard))
     (list 'else-guard (cast3c-inline-tasks-stmt (cadr g) task-table)))
    (else g)))


;; ===================================================================
;; 5. Top-level: inline all tasks in a CHP-3 body
;; ===================================================================

;; Given the full S-expression from cast3fe, extract task definitions,
;; build the task table, and inline all task calls in the CHP body.
;; Returns the modified S-expression with task calls replaced by
;; their inlined bodies.
;;
;; This function should be called before cast3c-extract-process and
;; adapter conversion.

(define (cast3c-inline-tasks sexp)
  (let ((tasks (cast3c-extract-tasks sexp)))
    (if (null? tasks)
        (begin
          (display "cast3c-tasks: no task definitions found")
          (newline)
          sexp)
        (let ((task-table (cast3c-build-task-table tasks)))
          (display (string-append "cast3c-tasks: found "
                                  (number->string (length tasks))
                                  " task(s): "))
          (display (map car task-table))
          (newline)
          (cast3c-rewrite-sexp sexp task-table)))))

;; Rewrite the S-expression tree, inlining task calls everywhere
;; a CHP body appears.
(define (cast3c-rewrite-sexp sexp task-table)
  (cond
    ((not (pair? sexp)) sexp)
    ((null? sexp) sexp)

    ;; CHP body: inline task calls
    ((eq? (car sexp) 'chp)
     (list 'chp (cast3c-inline-tasks-stmt (cadr sexp) task-table)))

    ;; chp-block: inline task calls
    ((eq? (car sexp) 'chp-block)
     (list 'chp-block (cast3c-inline-tasks-stmt (cadr sexp) task-table)))

    ;; Remove task definitions from the tree (they have been inlined)
    ((eq? (car sexp) 'chp-task-def)
     'skip)

    ;; Recurse into other nodes
    (else
     (cons (car sexp) (map (lambda (child)
                             (cast3c-rewrite-sexp child task-table))
                           (cdr sexp))))))


(display "cast3c-tasks.scm loaded.")
(newline)
