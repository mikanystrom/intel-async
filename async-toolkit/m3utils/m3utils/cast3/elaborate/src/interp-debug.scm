;;; interp-debug.scm — CHP-3 interpreter debugger
;;;
;;; Optional module: load AFTER interp.scm.  Zero modifications to
;;; interp.scm.  Zero modifications to the M3 binary.  When not loaded,
;;; zero overhead.
;;;
;;; Usage:
;;;   (load "interp.scm")
;;;   (load "interp-debug.scm")
;;;   (debug-trace #t)               ;; enable trace output
;;;   (interp-design design '() 1000)
;;;
;;; Copyright (c) 2026 Mika Nyström.  All rights reserved.
;;; SPDX-License-Identifier: Apache-2.0

;; ====================================================================
;; Node accessors for structured S-expressions used in this file
;; ====================================================================
;;
;; See coding-practices.tex: use accessors, not bare car/cdr.

;; --- id: (id NAME) ---
;; Same as node-id.scm; defined here for standalone use.
(define (id? x) (and (pair? x) (eq? (car x) 'id)))
(define (id-name x) (cadr x))
;; --- Literal: (int-lit VALUE) / (hex-lit VALUE) / (bool-lit VALUE) / (string-lit VALUE) ---
(define (lit-value e) (cadr e))
;; --- Binary expression: (OP LEFT RIGHT) ---
(define (binop-left e) (cadr e))
(define (binop-right e) (caddr e))
;; --- Unary expression: (OP ARG) ---
(define (unop-arg e) (cadr e))
;; --- array-access: (array-access BASE INDEX) ---
;; Local names to avoid colliding with cspc's recursive array-access-base.
(define (dbg-array-access-base e) (cadr e))
(define (dbg-array-access-index e) (caddr e))
;; --- array-slice: (array-slice BASE LO HI) ---
(define (array-slice-base e) (cadr e))
(define (array-slice-lo e) (caddr e))
(define (array-slice-hi e) (cadddr e))
;; --- bit-range: (bit-range EXPR HI LO) ---
(define (bit-range-base e) (cadr e))
(define (bit-range-hi e) (caddr e))
(define (bit-range-lo e) (cadddr e))
;; --- apply: (apply CALLEE ARGS...) ---
;; callee is (id name) or a string
(define (apply-callee-name e)
  (let ((c (cadr e)))
    (cond ((id? c) (symbol->string (id-name c)))
          ((and (pair? c) (eq? (car c) 'ident)) (symbol->string (cadr c)))
          ((string? c) c)
          ((symbol? c) (symbol->string c))
          (else "?"))))
(define (apply-args e) (cddr e))
;; --- call-qualified: (call-qualified INTF FUNC ARGS...) ---
(define (call-qualified-intf e) (cadr e))
(define (call-qualified-func e) (caddr e))
(define (call-qualified-args e) (cdddr e))
;; --- cond-expr: (cond-expr TEST THEN ELSE) ---
(define (cond-expr-test e) (cadr e))
(define (cond-expr-then e) (caddr e))
(define (cond-expr-else e) (cadddr e))
;; --- assign: (assign LHS RHS) --- also ghost-assign
(define (assign-lhs s) (cadr s))
(define (assign-rhs s) (caddr s))
;; --- send: (send CHAN VAL) ---
(define (send-chan s) (cadr s))
(define (send-val s) (caddr s))
;; --- recv: (recv CHAN VAR) / (recv-discard CHAN) ---
(define (recv-chan s) (cadr s))
(define (recv-var s) (caddr s))
(define (recv-discard-port s) (cadr s))
;; --- var-decl: (var-decl NAME ...) ---
(define (var-decl-name s) (cadr s))
;; --- var-decl-init: (var-decl-init NAME TYPE INIT) ---
(define (var-decl-init-val s) (cadddr s))
;; --- def-name: (chp-proc-def NAME ...) etc. ---
(define (def-name d) (cadr d))
;; --- breakpoint: (PRED LABEL) ---
(define (breakpoint-pred bp) (car bp))
(define (breakpoint-label bp) (cadr bp))
;; --- result: (done ENV) ---
(define (result-env r) (cadr r))
;; --- vec-array: (vec-array TYPE VECTOR) ---
(define (vec-array-vector va) (caddr va))
;; --- design-first-proc: (flat-design PROC ...) ---
(define (design-first-proc d) (cadr d))


;; ====================================================================
;; Phase 1: Core hook and trace
;; ====================================================================

;; Save the original interp-stmt before wrapping.
(define *original-interp-stmt* interp-stmt)

;; --- Global debugger state ---
(define *debug-enabled*      #f)   ;; master switch
(define *debug-trace-on*     #f)   ;; trace output
(define *debug-trace-mode*   'all) ;; 'all, 'calls, 'assigns, 'channels
(define *debug-step-counter* 0)    ;; global step count
(define *debug-call-depth*   0)    ;; nesting level for nested numbering
(define *debug-call-stack*   '())  ;; call stack for backtrace
(define *debug-watches*      '())  ;; list of watch names
(define *debug-watch-prev*   '())  ;; alist of (name . prev-value)
(define *debug-breakpoints*  '())  ;; list of (pred label) pairs
(define *debug-step-mode*    #f)   ;; 'step, 'next, 'finish, 'run-N, or #f
(define *debug-step-target*  #f)   ;; target for 'run-N or 'finish
(define *debug-process-name* #f)   ;; current process name (multi-process)
(define *debug-process-filter* #f) ;; filter trace to one process name

;; ====================================================================
;; Pretty-printer: S-expression → CHP source syntax
;; ====================================================================

(define (pp-expr e)
  ;; Convert an S-expression expression to readable CHP syntax.
  (cond
   ((not (pair? e)) (if (number? e) (number->string e)
                        (if (string? e) e
                            (if (symbol? e) e
                                (stringify e)))))
   (else
    (let ((tag (car e)))
      (case tag
        ((int-lit)    (number->string (lit-value e)))
        ((hex-lit)    (string-append "0x" (number->string (lit-value e) 16)))
        ((bool-lit)   (if (lit-value e) "true" "false"))
        ((string-lit) (lit-value e))
        ((add)  (string-append (pp-expr (binop-left e)) " + "  (pp-expr (binop-right e))))
        ((sub)  (string-append (pp-expr (binop-left e)) " - "  (pp-expr (binop-right e))))
        ((mul)  (string-append (pp-expr (binop-left e)) " * "  (pp-expr (binop-right e))))
        ((div)  (string-append (pp-expr (binop-left e)) " / "  (pp-expr (binop-right e))))
        ((mod)  (string-append (pp-expr (binop-left e)) " % "  (pp-expr (binop-right e))))
        ((exp)  (string-append (pp-expr (binop-left e)) " ** " (pp-expr (binop-right e))))
        ((eq)   (string-append (pp-expr (binop-left e)) " = "  (pp-expr (binop-right e))))
        ((ne)   (string-append (pp-expr (binop-left e)) " # "  (pp-expr (binop-right e))))
        ((lt)   (string-append (pp-expr (binop-left e)) " < "  (pp-expr (binop-right e))))
        ((gt)   (string-append (pp-expr (binop-left e)) " > "  (pp-expr (binop-right e))))
        ((le)   (string-append (pp-expr (binop-left e)) " <= " (pp-expr (binop-right e))))
        ((ge)   (string-append (pp-expr (binop-left e)) " >= " (pp-expr (binop-right e))))
        ((bit-and) (string-append (pp-expr (binop-left e)) " & "  (pp-expr (binop-right e))))
        ((bit-or)  (string-append (pp-expr (binop-left e)) " | "  (pp-expr (binop-right e))))
        ((bit-xor) (string-append (pp-expr (binop-left e)) " ^ "  (pp-expr (binop-right e))))
        ((lshift)  (string-append (pp-expr (binop-left e)) " << " (pp-expr (binop-right e))))
        ((rshift)  (string-append (pp-expr (binop-left e)) " >> " (pp-expr (binop-right e))))
        ((&&)   (string-append (pp-expr (binop-left e)) " && " (pp-expr (binop-right e))))
        ((||)   (string-append (pp-expr (binop-left e)) " || " (pp-expr (binop-right e))))  ;; |
        ((neg)      (string-append "-" (pp-expr (unop-arg e))))
        ((bit-not)  (string-append "~" (pp-expr (unop-arg e))))
        ((not)      (string-append "~" (pp-expr (unop-arg e))))
        ((pos)      (pp-expr (unop-arg e)))
        ((array-access)
         (string-append (pp-expr (dbg-array-access-base e)) "[" (pp-expr (dbg-array-access-index e)) "]"))
        ((array-slice)
         (string-append (pp-expr (array-slice-base e)) "["
                        (pp-expr (array-slice-lo e)) ".." (pp-expr (array-slice-hi e)) "]"))
        ((bit-range)
         (string-append (pp-expr (bit-range-base e)) "{"
                        (pp-expr (bit-range-hi e)) ":" (pp-expr (bit-range-lo e)) "}"))
        ((probe)  (string-append "#" (pp-expr (unop-arg e))))
        ((number) (string-append "number(" (pp-expr (unop-arg e)) ")"))
        ((apply)
         (let ((name (apply-callee-name e))
               (args (apply-args e)))
           (string-append name "("
                          (pp-expr-list args) ")")))
        ((call-qualified)
         (string-append (call-qualified-intf e) "." (call-qualified-func e) "("
                        (pp-expr-list (call-qualified-args e)) ")"))
        ((nondet) "_")
        ((none)   "none")
        ((cond-expr)
         (string-append "(? " (pp-expr (cond-expr-test e)) " -> "
                        (pp-expr (cond-expr-then e)) " : "
                        (pp-expr (cond-expr-else e)) ")"))
        ((first)    (string-append "first(" (pp-expr (unop-arg e)) ")"))
        ((last)     (string-append "last(" (pp-expr (unop-arg e)) ")"))
        ((bitsize)  (string-append "bitsize(" (pp-expr (unop-arg e)) ")"))
        ((bytesize) (string-append "bytesize(" (pp-expr (unop-arg e)) ")"))
        ((abstract) (string-append "abstract(" (pp-expr (unop-arg e)) ")"))
        ((val)     (string-append "val(" (pp-expr (binop-left e)) ", "
                                  (pp-expr (binop-right e)) ")"))
        ((rep)     (string-append "rep(" (pp-expr (binop-left e)) ", "
                                  (pp-expr (binop-right e)) ")"))
        ((decode)  (string-append "decode(" (pp-expr (binop-left e)) ", "
                                  (pp-expr (binop-right e)) ")"))
        (else (stringify e)))))))

(define (pp-expr-list exprs)
  (if (null? exprs) ""
      (let loop ((rest (cdr exprs))
                 (acc (pp-expr (car exprs))))
        (if (null? rest) acc
            (loop (cdr rest)
                  (string-append acc ", " (pp-expr (car rest))))))))

(define (pp-lhs e) (pp-expr e))

(define (pp-stmt stmt)
  ;; Convert an S-expression statement to one-line CHP syntax.
  (if (not (pair? stmt)) (stringify stmt)
      (let ((tag (car stmt)))
        (case tag
          ((assign)
           (string-append "assign " (pp-lhs (assign-lhs stmt))
                          " := " (pp-expr (assign-rhs stmt))))
          ((send)
           (string-append (pp-expr (send-chan stmt)) "!"
                          (pp-expr (send-val stmt))))
          ((recv)
           (string-append (pp-expr (recv-chan stmt)) "?"
                          (pp-lhs (recv-var stmt))))
          ((recv-discard)
           (string-append (pp-expr (recv-discard-port stmt)) "?"))
          ((skip) "skip")
          ((abort) "abort")
          ((print)
           (string-append "print(" (pp-expr (unop-arg stmt)) ")"))
          ((assert)
           (string-append "assert(" (pp-expr (unop-arg stmt)) ")"))
          ((var-decl)
           (string-append "var " (var-decl-name stmt)))
          ((var-decl-init)
           (string-append "var " (var-decl-name stmt) " := "
                          (pp-expr (var-decl-init-val stmt))))
          ((ghost-assign)
           (string-append "ghost " (pp-lhs (assign-lhs stmt))
                          " := " (pp-expr (assign-rhs stmt))))
<<<<<<< HEAD
          ((call)
           (string-append (call-name stmt) "("
                          (pp-expr-list (call-args stmt)) ")"))
          ((sequence) "seq { ... }")
          ((parallel) "par { ... }")
=======
          ((apply)
           (string-append (apply-callee-name stmt) "("
                          (pp-expr-list (apply-args stmt)) ")"))
          ((seq) "seq { ... }")
          ((par) "par { ... }")
>>>>>>> bdd55be90 (cast3: unify call/apply — single node type (#136))
          ((loop) "loop { ... }")
          ((sel det-sel ndet-sel) "selection [ ... ]")
          ((simple-if) "if [ ... ]")
          ((chp-proc-def)
           (string-append "procedure " (def-name stmt)))
          ((chp-task-def)
           (string-append "task " (def-name stmt)))
          ((chp-block) "begin ... end")
          ((block)     "begin ... end")
          ((post-inc)
           (string-append (pp-expr (unop-arg stmt)) "++"))
          ((post-dec)
           (string-append (pp-expr (unop-arg stmt)) "--"))
          (else (stringify stmt))))))

;; ====================================================================
;; Step numbering: [NNNN] or [NNNN.D] for nested calls
;; ====================================================================

(define (debug-step-label)
  (let ((base (string-append "["
                (let ((s (number->string *debug-step-counter*)))
                  (let pad ((s s))
                    (if (>= (string-length s) 4) s
                        (pad (string-append "0" s))))))))
    (if (> *debug-call-depth* 0)
        (string-append base "." (number->string *debug-call-depth*) "]")
        (string-append base "]"))))

;; ====================================================================
;; Trace output
;; ====================================================================

(define (debug-should-trace? stmt)
  (case *debug-trace-mode*
    ((all) #t)
    ((calls)
     (and (pair? stmt)
          (memq (car stmt) '(apply call-qualified chp-proc-def chp-task-def))))
    ((assigns)
     (and (pair? stmt)
          (memq (car stmt) '(assign var-decl-init ghost-assign))))
    ((channels)
     (and (pair? stmt)
          (memq (car stmt) '(send recv recv-discard))))
    (else #t)))

(define (debug-trace-stmt stmt env)
  (if (and *debug-trace-on*
           (debug-should-trace? stmt)
           (or (not *debug-process-filter*)
               (and *debug-process-name*
                    (equal? *debug-process-name* *debug-process-filter*))))
      (let* ((label (debug-step-label))
             (indent (make-string (* *debug-call-depth* 2) #\space))
             (prefix (if *debug-process-name*
                         (string-append "[" *debug-process-name* ":" label "] ")
                         (string-append label " ")))
             (text (pp-stmt stmt))
             ;; For assigns, show the new value after execution
             (suffix ""))
        (display (string-append prefix indent text suffix))
        (newline))))

(define (debug-trace-value stmt env)
  ;; After an assign, show the resulting value
  (if (and *debug-trace-on* (pair? stmt) (eq? (car stmt) 'assign))
      (let* ((lhs (assign-lhs stmt))
             (name (cond ((id? lhs)
                          (symbol->string (id-name lhs)))
                         (else #f))))
        (if name
            (let ((val (env-lookup-or-not-found env name)))
              (if (not (eq? val *env-not-found*))
                  (begin
                    (display (string-append "    ; " name ": "
                                            (value->string val)))
                    (newline))))))))

;; ====================================================================
;; Phase 2: Variable watch
;; ====================================================================

(define (debug-watch . names)
  (set! *debug-watches* (append *debug-watches* names))
  (set! *debug-enabled* #t)  ;; watches require the debug hook
  (display (string-append "Watching: "
             (apply string-append
                    (map (lambda (n) (string-append n " ")) names))))
  (newline))

(define (debug-unwatch . names)
  (for-each
   (lambda (n)
     (set! *debug-watches*
           (let loop ((ws *debug-watches*))
             (cond ((null? ws) '())
                   ((equal? (car ws) n) (loop (cdr ws)))
                   (else (cons (car ws) (loop (cdr ws))))))))
   names))

(define (debug-check-watches env)
  ;; Check each watched variable for value changes.
  (for-each
   (lambda (name)
     (let* ((val (env-lookup-or-not-found env name))
            (prev-entry (assoc name *debug-watch-prev*))
            (prev (if prev-entry (cdr prev-entry) '*unset*)))
       (if (not (eq? val *env-not-found*))
           (if (not (equal? val prev))
               (begin
                 (display (string-append "  WATCH " name ": "
                                         (value->string prev) " -> "
                                         (value->string val)))
                 (newline)
                 ;; Update prev
                 (if prev-entry
                     (set-cdr! prev-entry val)
                     (set! *debug-watch-prev*
                           (cons (cons name val) *debug-watch-prev*))))))))
   *debug-watches*))

(define (debug-dump-env env . args)
  ;; Print all bindings in the environment.
  ;; Optional args: "pattern" or 'arrays or 'scalars
  (let ((filter-fn
         (cond
          ((null? args) (lambda (n v) #t))
          ((string? (car args))
           (let ((pat (car args)))
             (lambda (n v)
               ;; Simple substring match
               (let sloop ((i 0))
                 (cond ((> (+ i (string-length pat)) (string-length n)) #f)
                       ((equal? (substring n i (+ i (string-length pat))) pat) #t)
                       (else (sloop (+ i 1))))))))
          ((eq? (car args) 'arrays)
           (lambda (n v) (or (vec-array? v) (array-slice-view? v))))
          ((eq? (car args) 'scalars)
           (lambda (n v) (not (or (vec-array? v) (array-slice-view? v)
                                   (and (pair? v) (pair? (car v))
                                        (string? (caar v)))))))
          (else (lambda (n v) #t)))))
    (display "=== Environment dump ===") (newline)
    (let scope-loop ((scopes env) (depth 0))
      (if (not (null? scopes))
          (begin
            (let ((scope (car scopes)))
              ;; Walk hash table entries
              (scope 'for-each
                     (lambda (name box)
                       (let* ((raw-val (vector-ref box 0))
                              (val (cond
                                    ((ref-cell? raw-val) (ref-cell-read raw-val))
                                    ((array-elem-ref? raw-val) (array-elem-ref-read raw-val))
                                    ((field-ref? raw-val) (field-ref-read raw-val))
                                    (else raw-val))))
                         (if (filter-fn name val)
                             (begin
                               (display (string-append "  " name " = "
                                                       (debug-format-value val)))
                               (newline)))))))
            (scope-loop (cdr scopes) (+ depth 1)))))))

(define (debug-format-value val)
  ;; Format a value for display, with compact array formatting.
  (cond
   ((vec-array? val)
    (let* ((vec (vec-array-vector val))
           (len (vector-length vec)))
      (if (<= len 32)
          ;; Small array: show all elements
          (let loop ((i 0) (acc "["))
            (if (>= i len)
                (string-append acc "]")
                (loop (+ i 1)
                      (string-append acc
                                     (if (> i 0)
                                         (if (= (remainder i 8) 0) "\n    " " ")
                                         "")
                                     (value->string (vector-ref vec i))))))
          ;; Large array: show first 8 + last 4
          (string-append "[" (number->string len) " elems: "
                         (value->string (vector-ref vec 0)) " "
                         (value->string (vector-ref vec 1)) " ... "
                         (value->string (vector-ref vec (- len 2))) " "
                         (value->string (vector-ref vec (- len 1))) "]"))))
   ((array-slice-view? val)
    (let ((len (array-slice-view-length val)))
      (string-append "[slice:" (number->string len) " elems]")))
   (else (value->string val))))

;; ====================================================================
;; Phase 3: Breakpoints and stepping
;; ====================================================================

(define (debug-break pred . label)
  ;; Register a breakpoint predicate.
  (let ((lbl (if (pair? label) (car label) "custom")))
    (set! *debug-breakpoints*
          (cons (list pred lbl) *debug-breakpoints*))
    (set! *debug-enabled* #t)  ;; breakpoints require the debug hook
    (display (string-append "Breakpoint set: " lbl)) (newline)))

(define (debug-break-on-write varname)
  (debug-break
   (lambda (stmt env)
     (and (pair? stmt) (eq? (car stmt) 'assign)
          (id? (assign-lhs stmt))
          (equal? (symbol->string (id-name (assign-lhs stmt))) varname)))
   (string-append "write " varname)))

(define (debug-break-at-step n)
  (debug-break
   (lambda (stmt env) (= *debug-step-counter* n))
   (string-append "step " (number->string n))))

(define (debug-break-on-call procname)
  (debug-break
   (lambda (stmt env)
     (and (pair? stmt) (eq? (car stmt) 'apply)
          (equal? (apply-callee-name stmt) procname)))
   (string-append "call " procname)))

(define (debug-break-on-send chan)
  (debug-break
   (lambda (stmt env)
     (and (pair? stmt) (eq? (car stmt) 'send)
          (id? (send-chan stmt))
          (equal? (symbol->string (id-name (send-chan stmt))) chan)))
   (string-append "send " chan)))

(define (debug-break-on-recv chan)
  (debug-break
   (lambda (stmt env)
     (and (pair? stmt) (eq? (car stmt) 'recv)
          (id? (recv-chan stmt))
          (equal? (symbol->string (id-name (recv-chan stmt))) chan)))
   (string-append "recv " chan)))

(define (debug-check-breakpoints stmt env)
  ;; Check all breakpoints. Return label of first matching, or #f.
  (let loop ((bps *debug-breakpoints*))
    (cond
     ((null? bps) #f)
     (((breakpoint-pred (car bps)) stmt env) (breakpoint-label (car bps)))
     (else (loop (cdr bps))))))

;; ====================================================================
;; Call stack
;; ====================================================================

(define (debug-push-call name)
  (set! *debug-call-stack* (cons name *debug-call-stack*))
  (set! *debug-call-depth* (+ *debug-call-depth* 1)))

(define (debug-pop-call)
  (if (pair? *debug-call-stack*)
      (set! *debug-call-stack* (cdr *debug-call-stack*)))
  (if (> *debug-call-depth* 0)
      (set! *debug-call-depth* (- *debug-call-depth* 1))))

(define (debug-backtrace)
  (display "=== Call stack ===") (newline)
  (let loop ((stack *debug-call-stack*) (i 0))
    (if (pair? stack)
        (begin
          (display (string-append "  #" (number->string i) " " (car stack)))
          (newline)
          (loop (cdr stack) (+ i 1)))))
  (display "=== End ===") (newline))

;; ====================================================================
;; Interactive debug REPL
;; ====================================================================

(define (debug-repl stmt env channels)
  ;; Interactive debug loop. Returns a command:
  ;; 'continue, 'step, 'next, 'finish, 'quit, or ('run N)
  (let loop ()
    (display "debug> ")
    (let ((cmd (read)))
      (cond
       ((eof-object? cmd) 'quit)
       ((eq? cmd 'env)
        (debug-dump-env env)
        (loop))
       ((eq? cmd 'backtrace)
        (debug-backtrace)
        (loop))
       ((eq? cmd 'bt)
        (debug-backtrace)
        (loop))
       ((eq? cmd 'step) 'step)
       ((eq? cmd 'next) 'next)
       ((eq? cmd 'finish) 'finish)
       ((eq? cmd 'continue) 'continue)
       ((eq? cmd 'c) 'continue)
       ((eq? cmd 'quit) 'quit)
       ((eq? cmd 'q) 'quit)
       ((and (pair? cmd) (eq? (car cmd) 'eval))
        (let ((result (eval (cadr cmd))))
          (display result) (newline))
        (loop))
       ((and (pair? cmd) (eq? (car cmd) 'run))
        (list 'run (cadr cmd)))
       ((eq? cmd 'watches)
        (display (string-append "Watches: "
                   (apply string-append
                          (map (lambda (n) (string-append n " "))
                               *debug-watches*))))
        (newline)
        (loop))
       (else
        (display "Commands: env, eval EXPR, step, next, finish, continue, run N, backtrace, quit")
        (newline)
        (loop))))))

;; ====================================================================
;; The wrapper: install debug hook around interp-stmt
;; ====================================================================

(define (debug-interp-stmt stmt env channels trace)
  ;; The debug wrapper around interp-stmt.
  (if (not *debug-enabled*)
      ;; Fast path: debugger disabled, call original directly
      (*original-interp-stmt* stmt env channels trace)
      ;; Debug path
      (begin
        (set! *debug-step-counter* (+ *debug-step-counter* 1))

        ;; Track call entry/exit
        (if (and (pair? stmt) (eq? (car stmt) 'apply))
            (debug-push-call (apply-callee-name stmt)))

        ;; Trace output (before execution)
        (debug-trace-stmt stmt env)

        ;; Check breakpoints
        (let ((bp-label (debug-check-breakpoints stmt env)))
          (if bp-label
              (begin
                (display (string-append "BREAK at step "
                           (number->string *debug-step-counter*)
                           ": " bp-label))
                (newline)
                (let ((cmd (debug-repl stmt env channels)))
                  (cond
                   ((eq? cmd 'quit)
                    (error "Debug: quit"))
                   ((eq? cmd 'step)
                    (set! *debug-step-mode* 'step)
                    (set! *debug-step-target* (+ *debug-step-counter* 1)))
                   ((eq? cmd 'next)
                    (set! *debug-step-mode* 'next)
                    (set! *debug-step-target* *debug-call-depth*))
                   ((eq? cmd 'finish)
                    (set! *debug-step-mode* 'finish)
                    (set! *debug-step-target* (- *debug-call-depth* 1)))
                   ((and (pair? cmd) (eq? (car cmd) 'run))
                    (set! *debug-step-mode* 'run-N)
                    (set! *debug-step-target*
                          (+ *debug-step-counter* (cadr cmd))))
                   (else
                    (set! *debug-step-mode* #f)))))))

        ;; Check step mode
        (if *debug-step-mode*
            (case *debug-step-mode*
              ((step)
               (if (>= *debug-step-counter* *debug-step-target*)
                   (begin
                     (display (string-append "STEP at "
                                (number->string *debug-step-counter*)))
                     (newline)
                     (let ((cmd (debug-repl stmt env channels)))
                       (cond
                        ((eq? cmd 'continue)
                         (set! *debug-step-mode* #f))
                        ((eq? cmd 'step)
                         (set! *debug-step-target*
                               (+ *debug-step-counter* 1)))
                        ((eq? cmd 'quit)
                         (error "Debug: quit"))
                        (else
                         (set! *debug-step-mode* #f)))))))
              ((next)
               (if (<= *debug-call-depth* *debug-step-target*)
                   (begin
                     (display "NEXT") (newline)
                     (let ((cmd (debug-repl stmt env channels)))
                       (cond
                        ((eq? cmd 'continue)
                         (set! *debug-step-mode* #f))
                        ((eq? cmd 'step)
                         (set! *debug-step-mode* 'step)
                         (set! *debug-step-target*
                               (+ *debug-step-counter* 1)))
                        ((eq? cmd 'quit) (error "Debug: quit"))
                        (else (set! *debug-step-mode* #f)))))))
              ((finish)
               (if (<= *debug-call-depth* *debug-step-target*)
                   (begin
                     (set! *debug-step-mode* #f))))
              ((run-N)
               (if (>= *debug-step-counter* *debug-step-target*)
                   (begin
                     (display (string-append "PAUSE at step "
                                (number->string *debug-step-counter*)))
                     (newline)
                     (let ((cmd (debug-repl stmt env channels)))
                       (cond
                        ((eq? cmd 'continue) (set! *debug-step-mode* #f))
                        ((eq? cmd 'quit) (error "Debug: quit"))
                        (else (set! *debug-step-mode* #f)))))))))

        ;; Execute the original
        (let ((result (*original-interp-stmt* stmt env channels trace)))

          ;; Post-execution: show value for assigns
          (if (and (pair? result) (eq? (car result) 'done))
              (begin
                (debug-trace-value stmt (result-env result))
                (debug-check-watches (result-env result))))

          ;; Track call exit
          (if (and (pair? stmt) (eq? (car stmt) 'apply)
                   (pair? result) (eq? (car result) 'done))
              (debug-pop-call))

          result))))

;; Install the wrapper
(set! interp-stmt debug-interp-stmt)

;; ====================================================================
;; Phase 4: Multi-process support
;; ====================================================================

(define (debug-trace-process name)
  ;; Filter trace to a single process.
  (set! *debug-process-filter* name)
  (display (string-append "Trace filter: " (if name name "all")))
  (newline))

(define (debug-break-in-process procname pred . label)
  ;; Process-specific breakpoint.
  (let ((lbl (if (pair? label) (car label)
                 (string-append "in " procname))))
    (debug-break
     (lambda (stmt env)
       (and *debug-process-name*
            (equal? *debug-process-name* procname)
            (pred stmt env)))
     lbl)))

;; Hook to set process name: wrap par-scheduler's process runner.
;; The par-scheduler calls interp-stmt for each process; the process
;; name is carried in the sproc structure. We can't wrap par-scheduler
;; without modifying it, but we CAN wrap make-sproc to tag the name
;; onto the environment. Alternatively, we wrap the scheduler's step fn.
;;
;; Simpler approach: the trace shows process name from *debug-process-name*
;; which is set by wrapping run-single-process and run-design-multi-process.

(define *original-run-single-process* run-single-process)
(define *original-run-design-multi-process* run-design-multi-process)

(define (debug-run-single-process design channel-inputs max-steps . opt)
  ;; Extract process name from design
  (let ((proc (design-first-proc design)))
    (set! *debug-process-name* (if (pair? proc) (def-name proc) "?"))
    (apply *original-run-single-process*
           (cons design (cons channel-inputs (cons max-steps opt))))))

(set! run-single-process debug-run-single-process)

;; For multi-process: the par-scheduler calls interp-stmt directly.
;; Each sproc has a name. We can wrap the step function to set the
;; current process name. The simplest approach: wrap interp-stmt's
;; debug hook to check if we're in a multi-process context and
;; extract the name from the call stack or sproc context.
;; For now, the process name is set at single-process entry and
;; persists. Multi-process requires the scheduler to set it per step.

;; ====================================================================
;; Control functions
;; ====================================================================

(define (debug-trace on?)
  (set! *debug-trace-on* on?)
  ;; Enable the debug hook whenever trace, watches, or breakpoints active
  (set! *debug-enabled* (or on? (pair? *debug-watches*) (pair? *debug-breakpoints*)))
  (display (string-append "Debug trace: " (if on? "ON" "OFF")))
  (newline))

(define (debug-trace-filter mode)
  ;; mode: 'all, 'calls, 'assigns, 'channels
  (set! *debug-trace-mode* mode)
  (display (string-append "Trace filter: " (symbol->string mode)))
  (newline))

(define (debug-reset!)
  (set! *debug-step-counter* 0)
  (set! *debug-call-depth* 0)
  (set! *debug-call-stack* '())
  (set! *debug-watches* '())
  (set! *debug-watch-prev* '())
  (set! *debug-breakpoints* '())
  (set! *debug-step-mode* #f)
  (set! *debug-step-target* #f)
  (set! *debug-process-name* #f)
  (set! *debug-process-filter* #f))

;; ====================================================================
;; Phase 5: Expression tracing (wrap eval-expr)
;; ====================================================================

(define *original-eval-expr-debug* eval-expr)
(define *debug-expr-trace-on* #f)   ;; separate from stmt trace
(define *debug-channel-watches* '()) ;; list of channel names to trace
(define *debug-break-env-snapshot* '()) ;; env snapshot at last break

(define (debug-format-val v)
  ;; Compact value formatting for trace output.
  (cond
   ((vec-array? v)
    (string-append "<array[" (number->string (vector-length (vec-array-vector v))) "]>"))
   ((array-slice-view? v)
    (string-append "<slice[" (number->string (array-slice-view-length v)) "]>"))
   ((and (pair? v) (pair? (car v)) (string? (caar v)))
    "<record>")
   ((number? v) (number->string v))
   ((string? v) (string-append "\"" v "\""))
   ((boolean? v) (if v "true" "false"))
   (else (value->string v))))

(define (debug-eval-expr expr env channels)
  ;; Wrapper around eval-expr with optional tracing.
  (let ((result (*original-eval-expr-debug* expr env channels)))
    ;; Expression trace: print expr => result
    (if (and *debug-enabled* *debug-expr-trace-on*
             (pair? expr)
             ;; Skip trivial nodes to reduce noise
             (not (memq (car expr) '(int-lit bool-lit string-lit ident))))
        (let ((step-s (let ((s (number->string *debug-step-counter*)))
                        (let pad ((s s)) (if (>= (string-length s) 4) s (pad (string-append "0" s))))))
              (expr-text (pp-expr expr))
              (val-text (debug-format-val result)))
          (display (string-append "[" step-s ":expr] " expr-text " => " val-text))
          (newline)))
    result))

;; Install eval-expr wrapper (only when debugger is loaded)
(set! eval-expr debug-eval-expr)

;; ====================================================================
;; Phase 6: Enhanced call tracing with argument values
;; ====================================================================

(define (debug-trace-call-entry stmt env channels)
  ;; Print [call] with procedure name and argument VALUES.
  (if (and *debug-enabled* *debug-trace-on*
           (or (eq? *debug-trace-mode* 'all)
               (eq? *debug-trace-mode* 'calls)))
      (if (and (pair? stmt) (eq? (car stmt) 'apply))
          (let* ((proc-name (apply-callee-name stmt))
                 (raw-args (apply-args stmt))
                 (step-s (let ((s (number->string *debug-step-counter*)))
                           (let pad ((s s)) (if (>= (string-length s) 4) s (pad (string-append "0" s))))))
                 (arg-strs (map (lambda (a)
                                  (let ((v (*original-eval-expr-debug* a env channels)))
                                    (debug-format-val v)))
                                raw-args))
                 (args-text (if (null? arg-strs) ""
                                (let loop ((rest (cdr arg-strs))
                                           (acc (car arg-strs)))
                                  (if (null? rest) acc
                                      (loop (cdr rest)
                                            (string-append acc ", " (car rest))))))))
            (display (string-append "[" step-s ":call] " proc-name "(" args-text ")"))
            (newline)))))

(define (debug-trace-call-return stmt result)
  ;; Print [return] after a call completes.
  (if (and *debug-enabled* *debug-trace-on*
           (or (eq? *debug-trace-mode* 'all)
               (eq? *debug-trace-mode* 'calls)))
      (if (and (pair? stmt) (eq? (car stmt) 'apply)
               (pair? result) (eq? (car result) 'done))
          (let ((step-s (let ((s (number->string *debug-step-counter*)))
                          (let pad ((s s)) (if (>= (string-length s) 4) s (pad (string-append "0" s)))))))
            (display (string-append "[" step-s ":return] " (apply-callee-name stmt) " => done"))
            (newline)))))

;; ====================================================================
;; Phase 7: Guard evaluation tracing
;; ====================================================================

(define (debug-trace-guard-eval guard-expr result env)
  ;; Print guard evaluation result.
  (if (and *debug-enabled* *debug-trace-on*
           (or (eq? *debug-trace-mode* 'all)
               (eq? *debug-trace-mode* 'guards)))
      (let ((step-s (let ((s (number->string *debug-step-counter*)))
                      (let pad ((s s)) (if (>= (string-length s) 4) s (pad (string-append "0" s)))))))
        (display (string-append "[" step-s ":guard] "
                   (pp-expr guard-expr) " => "
                   (if result "true" "false")))
        (newline))))

(define (debug-trace-all-guards-false)
  (if (and *debug-enabled* *debug-trace-on*
           (or (eq? *debug-trace-mode* 'all)
               (eq? *debug-trace-mode* 'guards)))
      (let ((step-s (let ((s (number->string *debug-step-counter*)))
                      (let pad ((s s)) (if (>= (string-length s) 4) s (pad (string-append "0" s)))))))
        (display (string-append "[" step-s ":guard] ALL GUARDS FALSE — selection blocks"))
        (newline))))

;; ====================================================================
;; Phase 8: Channel watch
;; ====================================================================

(define (debug-watch-channel . names)
  ;; Watch send/recv on named channels.
  (set! *debug-channel-watches* (append *debug-channel-watches* names))
  (set! *debug-enabled* #t)
  (display (string-append "Channel watch: "
             (apply string-append
                    (map (lambda (n) (string-append n " ")) names))))
  (newline))

(define (debug-trace-channel-op stmt env channels)
  ;; Trace send/recv on watched channels.
  (if (and *debug-enabled* (pair? *debug-channel-watches*) (pair? stmt))
      (let ((tag (car stmt)))
        (cond
         ((eq? tag 'send)
          (let ((chan-name (if (and (pair? (send-chan stmt))
                                   (eq? (car (send-chan stmt)) 'id))
                              (let ((n (cadr (send-chan stmt))))
                                (symbol->string n)) #f)))
            (if (and chan-name (member chan-name *debug-channel-watches*))
                (let ((val (*original-eval-expr-debug* (send-val stmt) env channels))
                      (step-s (let ((s (number->string *debug-step-counter*)))
                                (let pad ((s s)) (if (>= (string-length s) 4) s (pad (string-append "0" s)))))))
                  (display (string-append "[" step-s ":chan] " chan-name " ! " (debug-format-val val)))
                  (newline)))))
         ((eq? tag 'recv)
          (let ((chan-name (if (and (pair? (recv-chan stmt))
                                   (eq? (car (recv-chan stmt)) 'id))
                              (let ((n (cadr (recv-chan stmt))))
                                (symbol->string n)) #f)))
            (if (and chan-name (member chan-name *debug-channel-watches*))
                (let ((step-s (let ((s (number->string *debug-step-counter*)))
                                (let pad ((s s)) (if (>= (string-length s) 4) s (pad (string-append "0" s)))))))
                  ;; Value not known until recv completes; print channel name
                  (display (string-append "[" step-s ":chan] " chan-name " ? ..."))
                  (newline)))))))))

;; ====================================================================
;; Phase 9: Environment delta on break
;; ====================================================================

(define (debug-snapshot-env env)
  ;; Capture current env bindings for delta comparison.
  (let ((snapshot '()))
    (let scope-loop ((scopes env))
      (if (not (null? scopes))
          (begin
            ((car scopes) 'for-each
             (lambda (name box)
               (let ((v (vector-ref box 0)))
                 (let ((val (cond
                              ((ref-cell? v) (ref-cell-read v))
                              (else v))))
                   (set! snapshot (cons (cons name val) snapshot))))))
            (scope-loop (cdr scopes)))))
    snapshot))

(define (debug-show-env-delta env)
  ;; Show variables that changed since last break.
  (if (pair? *debug-break-env-snapshot*)
      (let ((current (debug-snapshot-env env)))
        (let loop ((items current) (changes '()))
          (if (null? items)
              (if (pair? changes)
                  (begin
                    (display "  Changed since last break:") (newline)
                    (for-each (lambda (c)
                      (display (string-append "    " (car c) ": "
                                 (debug-format-val (cdr c))))
                      (newline))
                      changes)))
              (let* ((name (caar items))
                     (val (cdar items))
                     (prev (assoc name *debug-break-env-snapshot*)))
                (if (or (not prev) (not (equal? val (cdr prev))))
                    (loop (cdr items) (cons (cons name val) changes))
                    (loop (cdr items) changes))))))))

;; ====================================================================
;; Re-install the interp-stmt wrapper with enhanced call/channel tracing
;; ====================================================================

(define (debug-interp-stmt-v2 stmt env channels trace)
  (if (not *debug-enabled*)
      (*original-interp-stmt* stmt env channels trace)
      (begin
        (set! *debug-step-counter* (+ *debug-step-counter* 1))

        ;; Track call entry
        (if (and (pair? stmt) (eq? (car stmt) 'apply))
            (begin
              (debug-push-call (apply-callee-name stmt))
              (debug-trace-call-entry stmt env channels)))

        ;; Channel watch
        (debug-trace-channel-op stmt env channels)

        ;; Trace output (before execution)
        (debug-trace-stmt stmt env)

        ;; Check breakpoints
        (let ((bp-label (debug-check-breakpoints stmt env)))
          (if bp-label
              (begin
                (display (string-append "BREAK at step "
                           (number->string *debug-step-counter*)
                           ": " bp-label))
                (newline)
                ;; Show env delta
                (debug-show-env-delta env)
                ;; Snapshot for next break
                (set! *debug-break-env-snapshot* (debug-snapshot-env env))
                (let ((cmd (debug-repl stmt env channels)))
                  (cond
                   ((eq? cmd 'quit) (error "Debug: quit"))
                   ((eq? cmd 'step)
                    (set! *debug-step-mode* 'step)
                    (set! *debug-step-target* (+ *debug-step-counter* 1)))
                   ((eq? cmd 'next)
                    (set! *debug-step-mode* 'next)
                    (set! *debug-step-target* *debug-call-depth*))
                   ((eq? cmd 'finish)
                    (set! *debug-step-mode* 'finish)
                    (set! *debug-step-target* (- *debug-call-depth* 1)))
                   ((and (pair? cmd) (eq? (car cmd) 'run))
                    (set! *debug-step-mode* 'run-N)
                    (set! *debug-step-target*
                          (+ *debug-step-counter* (cadr cmd))))
                   (else (set! *debug-step-mode* #f)))))))

        ;; Check step mode
        (if *debug-step-mode*
            (case *debug-step-mode*
              ((step)
               (if (>= *debug-step-counter* *debug-step-target*)
                   (begin
                     (display (string-append "STEP at "
                                (number->string *debug-step-counter*)))
                     (newline)
                     (let ((cmd (debug-repl stmt env channels)))
                       (cond
                        ((eq? cmd 'continue) (set! *debug-step-mode* #f))
                        ((eq? cmd 'step)
                         (set! *debug-step-target*
                               (+ *debug-step-counter* 1)))
                        ((eq? cmd 'quit) (error "Debug: quit"))
                        (else (set! *debug-step-mode* #f)))))))
              ((next)
               (if (<= *debug-call-depth* *debug-step-target*)
                   (begin
                     (display "NEXT") (newline)
                     (let ((cmd (debug-repl stmt env channels)))
                       (cond
                        ((eq? cmd 'continue) (set! *debug-step-mode* #f))
                        ((eq? cmd 'step)
                         (set! *debug-step-mode* 'step)
                         (set! *debug-step-target*
                               (+ *debug-step-counter* 1)))
                        ((eq? cmd 'quit) (error "Debug: quit"))
                        (else (set! *debug-step-mode* #f)))))))
              ((finish)
               (if (<= *debug-call-depth* *debug-step-target*)
                   (set! *debug-step-mode* #f)))
              ((run-N)
               (if (>= *debug-step-counter* *debug-step-target*)
                   (begin
                     (display (string-append "PAUSE at step "
                                (number->string *debug-step-counter*)))
                     (newline)
                     (let ((cmd (debug-repl stmt env channels)))
                       (cond
                        ((eq? cmd 'continue) (set! *debug-step-mode* #f))
                        ((eq? cmd 'quit) (error "Debug: quit"))
                        (else (set! *debug-step-mode* #f)))))))))

        ;; Execute the original
        (let ((result (*original-interp-stmt* stmt env channels trace)))

          ;; Post-execution: show value for assigns
          (if (and (pair? result) (eq? (car result) 'done))
              (begin
                (debug-trace-value stmt (result-env result))
                (debug-check-watches (result-env result))))

          ;; Track call exit + return trace
          (if (and (pair? stmt) (eq? (car stmt) 'apply))
              (begin
                (debug-trace-call-return stmt result)
                (if (and (pair? result) (eq? (car result) 'done))
                    (debug-pop-call))))

          result))))

;; Re-install with v2
(set! interp-stmt debug-interp-stmt-v2)

;; ====================================================================
;; Updated trace filter to include new modes
;; ====================================================================

(define (debug-trace-filter mode)
  ;; mode: 'all, 'calls, 'assigns, 'channels, 'exprs, 'guards
  (set! *debug-trace-mode* mode)
  ;; Enable/disable expression tracing
  (set! *debug-expr-trace-on* (or (eq? mode 'exprs) (eq? mode 'all-deep)))
  (display (string-append "Trace filter: " (symbol->string mode)))
  (newline))

;; Also update debug-should-trace? for new modes
(define (debug-should-trace? stmt)
  (case *debug-trace-mode*
    ((all all-deep) #t)
    ((calls)
     (and (pair? stmt)
          (memq (car stmt) '(apply call-qualified chp-proc-def chp-task-def))))
    ((assigns)
     (and (pair? stmt)
          (memq (car stmt) '(assign var-decl-init ghost-assign))))
    ((channels)
     (and (pair? stmt)
          (memq (car stmt) '(send recv recv-discard))))
    ((guards)
     (and (pair? stmt)
          (memq (car stmt) '(sel det-sel ndet-sel simple-if))))
    ((exprs) #f)  ;; expression tracing is handled separately
    (else #t)))

;; ====================================================================
;; Load banner
;; ====================================================================

(display "CHP-3 debugger loaded (v2 — with expression/call/guard tracing).") (newline)
(display "  (debug-trace #t)               — enable trace") (newline)
(display "  (debug-trace-filter 'calls)    — trace procedure calls") (newline)
(display "  (debug-trace-filter 'exprs)    — trace expression evaluation") (newline)
(display "  (debug-trace-filter 'guards)   — trace guard evaluation") (newline)
(display "  (debug-trace-filter 'channels) — trace send/recv") (newline)
(display "  (debug-trace-filter 'assigns)  — trace assignments") (newline)
(display "  (debug-watch \"pc\" \"reg\")       — watch variables") (newline)
(display "  (debug-watch-channel \"L\")      — trace channel L") (newline)
(display "  (debug-break-at-step 100)      — break at step 100") (newline)
(display "  (debug-break-on-write \"pc\")    — break on write to pc") (newline)
(display "  (debug-break-on-call \"fetch\")  — break on procedure call") (newline)
(display "  (debug-dump-env env)           — dump environment") (newline)
(display "  (debug-backtrace)              — show call stack") (newline)
(display "  (debug-reset!)                 — reset debugger state") (newline)
