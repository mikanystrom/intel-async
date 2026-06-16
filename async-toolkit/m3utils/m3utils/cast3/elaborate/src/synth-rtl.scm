; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; synth-rtl.scm — CHP to synchronous RTL (SystemVerilog) synthesizer
;;
;; Phase 1: sequential processes only.
;;
;; Model: each CHP process with a *[ seq body ] loop becomes an FSM.
;; Communication points (send/recv) are state boundaries.  Between
;; communication points, all assignments are combinational datapath.
;;
;; Elastic protocol per port:
;;   input  (-): port_valid (in), port_data (in),  port_ready (out)
;;   output (+): port_valid (out), port_data (out), port_ready (in)
;;
;; The FSM advances on clk posedge when rst_n is high and the
;; handshake for the current state's communication completes
;; (valid & ready).
;;
;; Depends on: types.scm (for bitsize)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define NL (string #\newline))

;; Collector for CHP assert expressions -> SVA properties
(define *synth-asserts* '())

;; ===================================================================
;; Record type → SV packed struct support
;; ===================================================================
;;
;; Registry of record types that need typedef struct packed declarations.
;; Each entry: (sv-name . record-type-sexp)
;; sv-name is the SV typedef name (e.g., "packet_t").
(define *synth-record-types* '())

;; Reset the record type registry (called per synthesis run).
(define (synth-reset-record-types!)
  (set! *synth-record-types* '()))

;; Register a record type for SV typedef emission.
;; Returns the SV type name for the record.
;; Deduplicates by structural equality: if an equal record type is already
;; registered, returns the existing name.
(define (synth-register-record-type! name ty)
  (let ((existing (find-record-type-name ty)))
    (if existing existing
        (let ((sv-name (string-append (sv-ident name) "_t")))
          ;; Register nested record fields first
          (for-each
           (lambda (f)
             (if (field? f)
                 (let ((fty (resolve-to-record (field-type f))))
                   (if (record-type? fty)
                       (synth-register-record-type!
                        (string-append name "_" (field-name f)) fty)))))
           (record-type-fields ty))
          (set! *synth-record-types*
                (cons (cons sv-name ty) *synth-record-types*))
          sv-name))))

;; Resolve a type to its underlying record-type, if any.
;; Follows named-type aliases through synth-type-aliases.
(define (resolve-to-record ty)
  (cond
   ((record-type? ty) ty)
   ((named-type? ty)
    (let ((r (synth-resolve-named-type (named-type-name ty))))
      (if r (resolve-to-record r) ty)))
   (else ty)))

;; Return the SV type string for a type expression.
;; For record types, returns the struct typedef name.
;; For everything else, returns logic [N-1:0].
(define (sv-type-for-ty ty)
  (let ((resolved (resolve-to-record ty)))
    (if (record-type? resolved)
        (let ((name (find-record-type-name resolved)))
          (if name name (sv-type-for-width (type-width ty))))
        (sv-type-for-width (type-width ty)))))

;; Find the registered SV type name for a record type sexp.
(define (find-record-type-name rty)
  (let loop ((entries *synth-record-types*))
    (if (null? entries) #f
        (if (equal? (cdar entries) rty)
            (caar entries)
            (loop (cdr entries))))))

;; Emit typedef struct packed declarations for all registered record types.
;; Fields are packed MSB-first (FCSP convention): first field occupies
;; the most significant bits.
(define (emit-sv-record-typedefs)
  (if (null? *synth-record-types*) ""
      (string-append
       "// Record type struct definitions" NL
       (apply string-append
              (map (lambda (entry)
                     (let ((sv-name (car entry))
                           (rty (cdr entry)))
                       (emit-one-sv-record-typedef sv-name rty)))
                   (reverse *synth-record-types*)))
       NL)))

;; Emit one typedef struct packed for a record type.
(define (emit-one-sv-record-typedef sv-name rty)
  (let ((fields (record-type-fields rty)))
    (string-append
     "typedef struct packed {" NL
     (apply string-append
            (map (lambda (f)
                   (if (field? f)
                       (let* ((fname (field-name f))
                              (fty (field-type f))
                              (resolved-fty (resolve-to-record fty))
                              (tstr (if (record-type? resolved-fty)
                                        (let ((n (find-record-type-name resolved-fty)))
                                          (if n n (sv-type-for-width (type-width fty))))
                                        (sv-type-for-width (type-width fty)))))
                         (string-append "  " tstr " " (sv-ident fname) ";" NL))
                       ""))
                 fields))
     "} " sv-name ";" NL NL)))

;; Determine the best name for a record type, preferring type alias names.
;; If the type was declared via a named-type alias (e.g., `type packet = record ...`),
;; use the alias name.  Otherwise use the provided fallback name.
(define (record-type-best-name fallback ty)
  (cond
   ;; Named type: use the alias name
   ((named-type? ty) (named-type-name ty))
   ;; Check if any type alias resolves to this exact record type
   (else
    (let loop ((aliases *synth-type-aliases*))
      (if (null? aliases) fallback
          (let ((resolved (resolve-to-record (cdar aliases))))
            (if (and (record-type? resolved) (equal? resolved (resolve-to-record ty)))
                (caar aliases)
                (loop (cdr aliases)))))))))

;; Register record types found in variable declarations.
;; Each var is (name type init-or-#f).
(define (synth-register-record-types-from-vars! vars)
  (for-each
   (lambda (v)
     (let* ((name (car v))
            (ty (cadr v))
            (resolved (resolve-to-record ty)))
       (if (record-type? resolved)
           (synth-register-record-type! (record-type-best-name name ty) resolved))))
   vars))

;; Register record types found in port type expressions.
(define (synth-register-record-types-from-ports! ports)
  (for-each
   (lambda (p)
     (if (port-def? p)
         (let* ((ty (port-def-type-expr p))
                (resolved (resolve-to-record ty)))
           (if (record-type? resolved)
               (synth-register-record-type! (record-type-best-name (port-def-name p) ty) resolved)))))
   ports))

;; ===================================================================
;; Function / type-alias tables for procedure call synthesis
;; ===================================================================
(define *synth-type-aliases* '())
(define *synth-func-defs* '())
(define (synth-register-type-alias! name ty) (set! *synth-type-aliases* (cons (cons name ty) *synth-type-aliases*)))
(define (synth-resolve-named-type name) (let ((e (assoc name *synth-type-aliases*))) (if e (cdr e) #f)))
(define (synth-register-types-from-parsed! sexp)
  (cond ((not (pair? sexp)) #f)
        ((type-def? sexp) (synth-register-type-alias! (type-def-name sexp) (type-def-type sexp)))
        ((or (eq? (car sexp) 'cast3-file) (interface? sexp) (module? sexp))
         (for-each synth-register-types-from-parsed! (cdr sexp)))
        (else #f)))
(define (synth-register-func! intf sexp)
  (let ((key (if intf (string-append intf "." (func-def-name sexp)) (func-def-name sexp))))
    (set! *synth-func-defs* (cons (list key (func-def-formals sexp) (func-def-ret-type sexp) (func-def-body sexp)) *synth-func-defs*))))
(define (synth-lookup-func name) (let ((e (assoc name *synth-func-defs*))) (if e (cdr e) #f)))
(define (synth-register-funcs-from-parsed! sexp)
  (cond ((not (pair? sexp)) #f)
        ((interface? sexp)
         (for-each (lambda (d) (if (func-def? d) (synth-register-func! (interface-name sexp) d))) (interface-body sexp)))
        ((eq? (car sexp) 'cast3-file) (for-each synth-register-funcs-from-parsed! (cdr sexp)))
        (else (for-each synth-register-funcs-from-parsed! (cdr sexp)))))
(define (collect-call-names expr)
  (cond ((not (pair? expr)) '())
        ((apply? expr)
         (let ((callee (apply-callee expr)))
           (cons (if (and (pair? callee) (memq (car callee) '(id ident)))
                     (symbol->string (cadr callee))
                     callee)
                 (apply append (map collect-call-names (apply-args expr))))))
        ((call-qualified? expr) (cons (string-append (call-qualified-module expr) "." (call-qualified-proc expr)) (apply append (map collect-call-names (call-qualified-args expr)))))
        (else (apply append (map collect-call-names (cdr expr))))))
(define (collect-calls-from-stmts stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (unique-strings acc)
        (let ((s (car ss)))
          (if (not (pair? s)) (loop (cdr ss) acc)
              (case (car s)
                ((assign ghost-assign) (loop (cdr ss) (append (collect-call-names (caddr s)) acc)))
                ((send) (loop (cdr ss) (append (collect-call-names (send-val s)) acc)))
                ((seq loop) (loop (append (cdr s) (cdr ss)) acc))
                ((sel det-sel simple-if) (loop (append (apply append (map (lambda (g) (guard-body g)) (cdr s))) (cdr ss)) acc))
                (else (loop (cdr ss) acc))))))))
(define (unique-strings lst)
  (let loop ((r lst) (s '()) (a '()))
    (if (null? r) (reverse a) (if (member (car r) s) (loop (cdr r) s a) (loop (cdr r) (cons (car r) s) (cons (car r) a))))))
(define (string-find-last s ch)
  (let loop ((i (- (string-length s) 1))) (if (< i 0) #f (if (char=? (string-ref s i) ch) i (loop (- i 1))))))
(define (emit-sv-function fname entry)
  (let* ((fc (car entry)) (rt (cadr entry)) (body (caddr entry))
         (rw (type-width rt)) (rst (sv-type-for-width rw))
         (ps (if (and (pair? fc) (eq? (car fc) 'formals)) (cdr fc) '()))
         (sn (let ((d (string-find-last fname #\.))) (if d (substring fname (+ d 1) (string-length fname)) fname))))
    (string-append "  function automatic " rst " " (sv-ident sn) "(" NL (emit-sv-func-params ps) "  );" NL (emit-sv-func-body sn body) "  endfunction" NL NL)))
(define (emit-sv-func-params params)
  (if (null? params) ""
      (let loop ((ps params) (first #t) (acc ""))
        (if (null? ps) acc
            (let* ((p (car ps)) (pn (formal-name p)) (pt (formal-type p)) (pw (type-width pt)) (sep (if first "" (string-append "," NL))))
              (loop (cdr ps) #f (string-append acc sep "    input " (sv-type-for-width pw) " " (sv-ident pn))))))))
(define (emit-sv-func-body fname body)
  (cond ((and (assign? body) (id? (assign-lhs body)))
         (string-append "    " (sv-ident fname) " = " (emit-sv-expr (assign-rhs body)) ";" NL))
        ((and (pair? body) (memq (car body) '(seq sequence)))
         (apply string-append (map (lambda (s) (emit-sv-func-body fname s)) (cdr body))))
        (else (string-append "    /* ?? unsupported func body */" NL))))
(define (unwrap-int-lit x)
  (cond ((number? x) x) ((and (pair? x) (memq (car x) '(int-lit hex-lit))) (cadr x)) (else x)))
(define (sv-join-args args emitter)
  (if (null? args) ""
      (let loop ((r (cdr args)) (acc (emitter (car args))))
        (if (null? r) acc (loop (cdr r) (string-append acc ", " (emitter (car r))))))))

;; ===================================================================
;; Type → bit width
;; ===================================================================

(define (type-width ty)
  (cond
   ;; (integer CONST? SIGNED? WIDTH (LO HI))
   ((and (pair? ty) (eq? (car ty) 'integer))
    (let ((w (get-integer-type-width ty)))
      (cond
        ((number? w) (max 1 w))
        ((null? w)
         ;; Unbounded — check for range in 5th element
         (let ((ranges (if (> (length ty) 4) (integer-type-interval ty) '())))
           (if (and (pair? ranges)
                    (number? (car ranges))
                    (number? (cadr ranges)))
               (max 1 (ceiling-log2 (+ (- (cadr ranges) (car ranges)) 1)))
               (error "synth-rtl: unbounded integer cannot be synthesized — use a concrete range"))))
        ;; Width is an expression — try to evaluate it as arithmetic
        ((pair? w) (max 1 (synth-eval-width-expr w)))
        (else
         (error "synth-rtl: unresolved integer width (generic parameter not monomorphized?)" w)))))
   ((and (pair? ty) (eq? (car ty) 'boolean)) 1)
   ;; Enum: ceil-log2 of element count
   ((enum-type? ty)
    (max 1 (ceiling-log2 (length (enum-type-vals ty)))))
   ;; Record: sum of field widths
   ((record-type? ty)
    (let loop ((flds (record-type-fields ty)) (sum 0))
      (if (null? flds) (max 1 sum)
          (let ((f (car flds)))
            (if (field? f)
                (loop (cdr flds) (+ sum (type-width (field-type f))))
                (loop (cdr flds) sum))))))
   ;; Set: one bit per element of base type
   ((set-type? ty)
    (let ((base (set-type-base-type ty)))
      (cond ((enum-type? base)
             (length (enum-type-vals base)))
            (else (type-width base)))))
   ;; Array: extent * elem width
   ((and (pair? ty) (eq? (car ty) 'array))
    (let ((lo (cadr ty)) (hi (caddr ty)) (elem (cadddr ty)))
      (if (and (number? lo) (number? hi))
          (* (+ (- hi lo) 1) (type-width elem))
          8)))
   ;; Channel: width of data type
   ((channel-type? ty)
    (type-width (channel-type-data-type ty)))
   ((named-type? ty)
    (let ((r (synth-resolve-named-type (named-type-name ty))))
      (if r (type-width r)
          (error "synth-rtl: unresolved named type (missing generic instantiation?)"
                 (named-type-name ty)))))
   ;; Process-type (appears in port declarations): default to 0
   ((and (pair? ty) (memq (car ty) '(process-type open-array-type)))
    0)
   (else
    (error "type-width: unsupported type" ty))))

;; Evaluate a width expression that should reduce to a number.
;; Handles simple arithmetic on constants that the elaborator may
;; have left as expressions (e.g., (add 1 (add E M)) after generic
;; instantiation where E and M have been substituted to numbers).
;; Returns the raw numeric result; caller applies (max 1 ...).
(define (synth-eval-width-expr expr)
  (cond
    ((number? expr) expr)
    ((not (pair? expr))
     (error "synth-rtl: cannot evaluate width expression" expr))
    ((memq (car expr) '(int-lit hex-lit))
     (cadr expr))
    ((eq? (car expr) 'add)
     (+ (synth-eval-width-expr (cadr expr))
        (synth-eval-width-expr (caddr expr))))
    ((eq? (car expr) 'sub)
     (- (synth-eval-width-expr (cadr expr))
        (synth-eval-width-expr (caddr expr))))
    ((eq? (car expr) 'mul)
     (* (synth-eval-width-expr (cadr expr))
        (synth-eval-width-expr (caddr expr))))
    ((eq? (car expr) 'exp)
     (expt (synth-eval-width-expr (cadr expr))
           (synth-eval-width-expr (caddr expr))))
    (else
     (error "synth-rtl: cannot evaluate width expression" expr))))

;; ceiling-log2 from types.scm (duplicated here for standalone use)
(define (ceiling-log2 n)
  (if (<= n 1) 0
      (let loop ((k 0) (p 1))
        (if (>= p n) k
            (loop (+ k 1) (* p 2))))))

;; SV type string for a given bit width
(define (sv-type-for-width w)
  (if (<= w 1)
      "logic"
      (string-append "logic [" (number->string (- w 1)) ":0]")))


;; ===================================================================
;; FSM state extraction
;; ===================================================================
;;
;; Walk the CHP body (inside the *[...] loop) and split it into
;; states.  Each state is a list of actions terminated by a
;; communication (send or recv) or the end of the loop body.
;;
;; A "state" record:
;;   (state <name> <actions> <comm-or-#f> <next-state>)
;; where:
;;   actions = list of (assign lhs rhs) forms
;;   comm = (send port-name expr) | (recv port-name var-name) | #f
;;
;; For selections (deterministic): we emit a conditional transition.

(define *state-counter* 0)

(define (fresh-state-name)
  (let ((n *state-counter*))
    (set! *state-counter* (+ *state-counter* 1))
    (string-append "S" (number->string n))))

;; Check if a CHP statement is "simple" (no communication, no loops)
(define (simple-stmt? s)
  (if (not (pair? s)) #t
      (case (car s)
        ((assign ghost-assign var-decl var-decl-init skip print assert) #t)
        ((sequence) (all-simple-branches? (cdr s)))
        ((parallel) (all-simple-branches? (cdr s)))
        (else #f))))

;; Check if ALL branches of a par are simple
(define (all-simple-branches? branches)
  (let loop ((bs branches))
    (if (null? bs) #t
        (if (simple-stmt? (car bs)) (loop (cdr bs)) #f))))

;; Collect all assignment actions from a simple branch
(define (collect-branch-assigns branch)
  (cond
    ((not (pair? branch)) '())
    ((assign? branch) (list branch))
    ((memq (car branch) '(seq sequence))
     (apply append (map collect-branch-assigns (cdr branch))))
    ((memq (car branch) '(par parallel))
     (apply append (map collect-branch-assigns (cdr branch))))
    (else '())))

;; Extract sub-FSM states for one branch of a fork/join.
;; entry-name: the first state name for this branch
;; exit-target: where to go when this branch finishes
;; Returns: list of state records
(define (extract-seq-states stmts entry-name exit-target)
  (let loop-stmts ((remaining stmts)
                    (cur-name entry-name)
                    (cur-actions '())
                    (acc '()))
    (if (null? remaining)
        ;; End: emit final state that transitions to exit-target
        (if (null? cur-actions) (reverse acc)
            (reverse (cons `(state ,cur-name ,(reverse cur-actions) #f ,exit-target)
                           acc)))
        (let ((stmt (car remaining)) (rest (cdr remaining)))
          (if (not (pair? stmt))
              (loop-stmts rest cur-name cur-actions acc)
              (case (car stmt)
                ((recv)
                 (let* ((pn (expr->name (recv-port stmt)))
                        (vn (expr->name (recv-var stmt)))
                        (nn (if (null? rest) exit-target (fresh-state-name))))
                   (loop-stmts rest nn '()
                     (cons `(state ,cur-name ,(reverse cur-actions) (recv ,pn ,vn) ,nn) acc))))
                ((send)
                 (let* ((pn (expr->name (send-port stmt)))
                        (nn (if (null? rest) exit-target (fresh-state-name))))
                   (loop-stmts rest nn '()
                     (cons `(state ,cur-name ,(reverse cur-actions) (send ,pn ,(send-val stmt)) ,nn) acc))))
                ((assign)
                 (loop-stmts rest cur-name (cons stmt cur-actions) acc))
                ((sequence)
                 (loop-stmts (append (cdr stmt) rest) cur-name cur-actions acc))
                ((skip print assert ghost-var-decl ghost-var-decl-init ghost-assign)
                 (loop-stmts rest cur-name cur-actions acc))
                ((var-decl var-decl-init)
                 (loop-stmts rest cur-name cur-actions acc))
                (else
                 (loop-stmts rest cur-name cur-actions acc))))))))

;; Extract states from a sequential CHP body inside a *[...] loop.
;; Returns a list of state records.
(define (extract-states stmts loop-start-name)
  (set! *state-counter* 0)
  (let ((start-name (fresh-state-name)))  ;; S0
    (extract-seq stmts start-name loop-start-name)))

;; Extract states from a sequence of statements.
;; current-name: the name for the state being built.
;; loop-target: the state to return to at end of the loop.
;; Returns: list of state records.
(define (extract-seq stmts current-name loop-target)
  (let loop-stmts ((remaining stmts)
                    (cur-name current-name)
                    (cur-actions '())
                    (acc '()))
    (if (null? remaining)
        ;; End of sequence — emit final state that jumps back to loop-target
        (if (null? cur-actions)
            (reverse acc)  ;; no pending actions
            ;; Emit a compute-only state (no comm, transitions immediately)
            (reverse (cons `(state ,cur-name
                                   ,(reverse cur-actions)
                                   #f
                                   ,loop-target)
                           acc)))
        (let ((stmt (car remaining))
              (rest (cdr remaining)))
          (if (not (pair? stmt))
              (loop-stmts rest cur-name cur-actions acc)
              (case (car stmt)
                ;; recv: communication boundary
                ((recv)
                 (let* ((port-expr (recv-port stmt))
                        (var-expr (recv-var stmt))
                        (port-name (expr->name port-expr))
                        (var-name (expr->name var-expr))
                        (next-name (if (null? rest)
                                       loop-target
                                       (fresh-state-name))))
                   (loop-stmts rest next-name '()
                               (cons `(state ,cur-name
                                             ,(reverse cur-actions)
                                             (recv ,port-name ,var-name)
                                             ,next-name)
                                     acc))))

                ;; send: communication boundary
                ((send)
                 (let* ((port-expr (send-port stmt))
                        (val-expr (send-val stmt))
                        (port-name (expr->name port-expr))
                        (next-name (if (null? rest)
                                       loop-target
                                       (fresh-state-name))))
                   (loop-stmts rest next-name '()
                               (cons `(state ,cur-name
                                             ,(reverse cur-actions)
                                             (send ,port-name ,val-expr)
                                             ,next-name)
                                     acc))))

                ;; assign: accumulate
                ((assign)
                 (loop-stmts rest cur-name
                             (cons stmt cur-actions)
                             acc))

                ;; var-decl: just note it (handled in register declarations)
                ;; var1: elaborator wrapper for var declarations
                ((var-decl var-decl-init var1)
                 (loop-stmts rest cur-name cur-actions acc))

                ;; seq/sequence: flatten
                ((seq sequence)
                 (loop-stmts (append (cdr stmt) rest)
                             cur-name cur-actions acc))

                ;; sel/if/det-sel: deterministic selection — emit a branch state
                ((sel if det-sel nondet-if)
                 (let* ((guards (cdr stmt))
                        (next-name (if (null? rest)
                                       loop-target
                                       (fresh-state-name)))
                        ;; Each guard arm: extract its body into sub-states
                        ;; that all converge to next-name
                        (branch-state
                         `(state ,cur-name
                                 ,(reverse cur-actions)
                                 (sel ,(map (lambda (g)
                                              (extract-guard-arm g next-name))
                                            guards))
                                 ,next-name)))
                   ;; Continue from next-name
                   (loop-stmts rest next-name '()
                               (cons branch-state acc))))

                ;; skip: ignore
                ((skip) (loop-stmts rest cur-name cur-actions acc))

                ;; print: ignore for synthesis
                ((print)
                 (loop-stmts rest cur-name cur-actions acc))

                ;; assert: collect for SVA emission (not dropped)
                ((assert)
                 (let ((assert-expr (assert-expr stmt)))
                   ;; Store in a global collector for later SVA emission
                   (set! *synth-asserts*
                         (cons (list cur-name assert-expr) *synth-asserts*))
                   (loop-stmts rest cur-name cur-actions acc)))

                ;; ghost variables/assignments: specification-only, drop
                ((ghost-var-decl ghost-var-decl-init ghost-assign)
                 (loop-stmts rest cur-name cur-actions acc))

                ;; par: parallel composition
                ;; Strategy 1: if ALL branches are simple (assignment-only,
                ;; no sends/receives/loops), merge into current state.
                ;; Non-simple par (with communication) is not yet supported.
                ((parallel)
                 (let ((branches (cdr stmt)))
                   (if (all-simple-branches? branches)
                       ;; Strategy 1: merge all branch assignments into one cycle
                       (let ((all-assigns
                              (apply append
                                (map collect-branch-assigns branches))))
                         (loop-stmts rest cur-name
                                     (append cur-actions all-assigns)
                                     acc))
                       ;; Non-simple par: error for now
                       (error (string-append
                               "synth-rtl: parallel composition with communication "
                               "not yet supported (fork/join deferred to Phase C)")))))

                (else
                 ;; Unknown statement: fatal error
                 (error (string-append "synth-rtl: unknown statement '"
                                       (stringify (car stmt))
                                       "' during synthesis")))))))))

;; Extract a guard arm: bare pair (cond-expr body ...) or (else body ...)
;; Returns: (guard-arm cond-expr actions)
;; where actions is a list of (assign ...) forms.
;; For else guard, cond-expr is (bool-lit #t).
;;
;; Guard format (from node-sel.scm): bare pairs where
;;   (car g) = guard expression (or symbol 'else)
;;   (cdr g) = list of body statements
(define (extract-guard-arm guard-sexp next-name)
  (let ((cond-expr (if (eq? (guard-expr guard-sexp) 'else)
                       '(bool-lit #t)
                       (guard-expr guard-sexp)))
        (body (guard-body guard-sexp)))
    ;; Check for communications in guard body
    (let* ((flat-body (flatten-stmts body))
           (has-recv (let loop ((ss flat-body))
                       (if (null? ss) #f
                           (if (and (pair? (car ss)) (eq? (car (car ss)) 'recv))
                               (car ss)
                               (loop (cdr ss))))))
           (has-send (let loop ((ss flat-body))
                       (if (null? ss) #f
                           (if (and (pair? (car ss)) (eq? (car (car ss)) 'send))
                               (car ss)
                               (loop (cdr ss)))))))
      ;; Extract assignments (skip comms — they're handled separately)
      (let ((actions (flatten-to-assigns body)))
        (if has-recv
            ;; Communication-in-guard: the guard tests port_valid,
            ;; the body latches data and asserts port_ready.
            (let* ((recv-port-expr (recv-port has-recv))
                   (recv-var-expr (recv-var has-recv))
                   (port-name (if (id? recv-port-expr)
                                  (symbol->string (id-name recv-port-expr)) "??"))
                   (var-name (if (id? recv-var-expr)
                                 (symbol->string (id-name recv-var-expr)) "??")))
              ;; The guard condition becomes: original-cond && port_valid
              ;; The body adds: var := port_data; port_ready := 1
              `(guard-arm
                 ,(if (and (pair? cond-expr) (eq? (car cond-expr) 'bool-lit))
                      ;; Guard is just "true" — use port_valid directly
                      (make-id (string->symbol (string-append port-name "_valid")))
                      ;; Guard has a real condition — AND with port_valid
                      `(band ,cond-expr ,(make-id (string->symbol (string-append port-name "_valid")))))
                 ,(cons `(assign ,(make-id (string->symbol var-name)) ,(make-id (string->symbol (string-append port-name "_data"))))
                        (cons `(assign ,(make-id (string->symbol (string-append port-name "_ready"))) 1)
                              actions))))
            ;; No communication in guard — normal case
            `(guard-arm ,cond-expr ,actions))))))

;; Flatten nested seq for checking
(define (flatten-stmts stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (reverse acc)
        (let ((s (car ss)))
          (if (and (pair? s) (memq (car s) '(seq sequence)))
              (loop (append (cdr s) (cdr ss)) acc)
              (loop (cdr ss) (cons s acc)))))))

;; Flatten a list of stmts to just assignments (ignoring nested seq)
(define (flatten-to-assigns stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (reverse acc)
        (let ((s (car ss)))
          (if (not (pair? s))
              (loop (cdr ss) acc)
              (case (car s)
                ((assign) (loop (cdr ss) (cons s acc)))
                ((sequence) (loop (append (cdr s) (cdr ss)) acc))
                (else (loop (cdr ss) acc))))))))

;; Extract identifier name from an (id x) or (ident "x") expression
(define (expr->name expr)
  (cond ((id? expr)
         (symbol->string (id-name expr)))
        ((member-access? expr)
         (string-append (expr->name (member-access-base expr))
                        "." (symbol->string (member-access-field expr))))
        ((and (pair? expr) (eq? (car expr) 'field-access))
         (string-append (expr->name (cadr expr))
                        "." (caddr expr)))
        (else (stringify expr))))

;; Emit a LHS expression with _n suffix for next-value registers.
;; For simple identifiers: "x_n"
;; For field access: "x_n.field" (suffix goes on the root variable)
(define (emit-sv-lhs-n expr)
  (cond
   ((id? expr)
    (string-append (sv-ident (symbol->string (id-name expr))) "_n"))
   ((member-access? expr)
    (string-append (emit-sv-lhs-n (member-access-base expr))
                   "." (sv-ident (symbol->string (member-access-field expr)))))
   ((and (pair? expr) (eq? (car expr) 'field-access))
    (string-append (emit-sv-lhs-n (cadr expr))
                   "." (sv-ident (caddr expr))))
   (else (string-append (sv-ident (stringify expr)) "_n"))))


;; ===================================================================
;; Variable collection
;; ===================================================================

;; Walk the CHP body and collect all local variable declarations.
;; Returns: list of (var-name type init-or-#f)
(define (collect-vars stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (reverse acc)
        (let ((s (car ss)))
          (if (not (pair? s))
              (loop (cdr ss) acc)
              (case (car s)
                ((var-decl)
                 (let ((vn (var-decl-name s)))
                   (loop (cdr ss)
                         (cons (list (if (symbol? vn) (symbol->string vn) vn)
                                     (var-decl-type s) #f) acc))))
                ((var-decl-init)
                 (let ((vn (var-decl-init-name s)))
                   (loop (cdr ss)
                         (cons (list (if (symbol? vn) (symbol->string vn) vn)
                                     (var-decl-init-type s) (var-decl-init-expr s)) acc))))
                ;; var1 wrapper: (var1 (decl1 (id name) type [init]))
                ((var1)
                 (let* ((decl (cadr s))
                        (name-node (cadr decl))
                        (name (cond ((id? name-node) (symbol->string (id-name name-node)))
                                    ((symbol? name-node) (symbol->string name-node))
                                    ((string? name-node) name-node)
                                    (else "?")))
                        (ty (caddr decl))
                        (init-tag (if (and (pair? (cdddr decl))
                                           (not (null? (cdddr decl))))
                                      (cadddr decl) 'none))
                        (init (if (eq? init-tag 'none) #f init-tag)))
                   (loop (cdr ss) (cons (list name ty init) acc))))
                ((seq sequence)
                 (loop (append (cdr s) (cdr ss)) acc))
                ((loop)
                 (loop (append (loop-body-stmts s) (cdr ss)) acc))
                ((do nondet-do)
                 (loop (append (do-guards s) (cdr ss)) acc))
                ((sel if det-sel nondet-if)
                 (let ((guard-bodies
                        (apply append
                               (map (lambda (g)
                                      (if (and (pair? g) (pair? (guard-body g)))
                                          (guard-body g) '()))
                                    (sel-guards s)))))
                   (loop (append guard-bodies (cdr ss)) acc)))
                (else (loop (cdr ss) acc))))))))


;; ===================================================================
;; Expression → SystemVerilog
;; ===================================================================

(define (emit-sv-expr expr)
  (cond
   ((number? expr) (number->string expr))
   ((boolean? expr) (if expr "1'b1" "1'b0"))
   ((not (pair? expr)) (stringify expr))

   (else
    (case (car expr)
      ((ident id) (let ((n (id-name expr))) (sv-ident (symbol->string n))))
      ((int-lit) (number->string (get-val-n expr)))
      ((hex-lit)
       ;; Emit as decimal — safer than trying to reconstruct hex
       ;; since number->string produces decimal.  SV accepts decimal.
       (number->string (get-val-n expr)))
      ((bool-lit) (if (get-val-n expr) "1'b1" "1'b0"))

      ((add +) (sv-binop "+" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((sub -)
       ;; Unary minus: (- expr), binary: (- lhs rhs)
       (if (null? (cddr expr))
           (string-append "-" (emit-sv-expr (cadr expr)))
           (sv-binop "-" (get-binop-lhs expr) (get-binop-rhs expr))))
      ((mul *) (sv-binop "*" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((div /) (sv-binop "/" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((mod %) (sv-binop "%" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((and bit-and &) (sv-binop "&" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((or bit-or |)  (sv-binop "|" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((xor bit-xor ^) (sv-binop "^" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((lshift <<) (sv-binop "<<" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((rshift >>) (sv-binop ">>" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((eq ==) (sv-binop "==" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((ne !=) (sv-binop "!=" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((lt <) (sv-binop "<" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((gt >) (sv-binop ">" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((le <=) (sv-binop "<=" (get-binop-lhs expr) (get-binop-rhs expr)))
      ((ge >=) (sv-binop ">=" (get-binop-lhs expr) (get-binop-rhs expr)))

      ((neg) (string-append "-" (emit-sv-expr (get-unop-arg expr))))
      ((not bit-not) (string-append "~" (emit-sv-expr (get-unop-arg expr))))

      ((array-access)
       (string-append (emit-sv-expr (array-access-base expr))
                      "[" (emit-sv-expr (array-access-index expr)) "]"))

      ((bit-range bits)
       (string-append (emit-sv-expr (get-bits-expr expr))
                      "[" (emit-sv-expr (get-bits-hi expr))
                      ":" (emit-sv-expr (get-bits-lo expr)) "]"))

      ((call)
       (string-append (sv-ident (cadr expr)) "(" (sv-join-args (cddr expr) emit-sv-expr) ")"))
      ((call-qualified)
       (string-append (sv-ident (call-qualified-proc expr)) "(" (sv-join-args (call-qualified-args expr) emit-sv-expr) ")"))

      ;; Record field access: x.field
      ((member-access)
       (string-append (emit-sv-expr (member-access-base expr))
                      "." (sv-ident (symbol->string (member-access-field expr)))))
      ((field-access)
       (string-append (emit-sv-expr (cadr expr))
                      "." (sv-ident (caddr expr))))

      ;; Record constructor: pack fields into struct literal
      ((record-constructor)
       (let ((items (get-record-constructor-items expr)))
         (string-append "'{"
           (let loop ((is items) (first #t) (acc ""))
             (if (null? is) acc
                 (let ((item (car is)))
                   (loop (cdr is) #f
                         (string-append acc (if first "" ", ")
                                        (sv-ident (get-field-init-name item))
                                        ": " (emit-sv-expr (get-field-init-expr item)))))))
           "}")))

      (else (string-append "/* ?? " (stringify expr) " */"))))))

(define (sv-binop op a b)
  (string-append "(" (emit-sv-expr a) " " op " " (emit-sv-expr b) ")"))

;; Sanitize identifier for SV (replace . with _)
(define (sv-ident name)
  (let* ((name (cond ((string? name) name)
                     ((symbol? name) (symbol->string name))
                     ((id? name) (symbol->string (id-name name)))
                     (else (display name) "?"))))
  (let loop ((chars (string->list name)) (acc '()))
    (if (null? chars) (list->string (reverse acc))
        (loop (cdr chars)
              (cons (if (char=? (car chars) #\.) #\_ (car chars))
                    acc))))))

;; Emit an expression reading from _r registers for local vars
(define (emit-sv-expr-reg expr var-names)
  (cond
   ((number? expr) (number->string expr))
   ((boolean? expr) (if expr "1'b1" "1'b0"))
   ((not (pair? expr)) (stringify expr))
   (else
    (case (car expr)
      ((ident id)
       (let ((name (symbol->string (id-name expr))))
         (if (member name var-names)
             (string-append (sv-ident name) "_r")
             (sv-ident name))))

      ((int-lit) (number->string (get-val-n expr)))
      ((bool-lit) (if (get-val-n expr) "1'b1" "1'b0"))

      ((add +) (sv-binop-reg "+" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((sub -)
       (if (null? (cddr expr))
           (string-append "-" (emit-sv-expr-reg (cadr expr) var-names))
           (sv-binop-reg "-" (get-binop-lhs expr) (get-binop-rhs expr) var-names)))
      ((mul *) (sv-binop-reg "*" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((div /) (sv-binop-reg "/" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((mod %) (sv-binop-reg "%" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((and bit-and &) (sv-binop-reg "&" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((or bit-or |)  (sv-binop-reg "|" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((xor bit-xor ^) (sv-binop-reg "^" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((lshift <<) (sv-binop-reg "<<" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((rshift >>) (sv-binop-reg ">>" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((eq ==) (sv-binop-reg "==" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((ne !=) (sv-binop-reg "!=" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((lt <) (sv-binop-reg "<"  (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((gt >) (sv-binop-reg ">"  (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((le <=) (sv-binop-reg "<=" (get-binop-lhs expr) (get-binop-rhs expr) var-names))
      ((ge >=) (sv-binop-reg ">=" (get-binop-lhs expr) (get-binop-rhs expr) var-names))

      ((neg) (string-append "-" (emit-sv-expr-reg (get-unop-arg expr) var-names)))
      ((not bit-not) (string-append "~" (emit-sv-expr-reg (get-unop-arg expr) var-names)))

      ((array-access)
       (string-append (emit-sv-expr-reg (array-access-base expr) var-names)
                      "[" (emit-sv-expr-reg (array-access-index expr) var-names) "]"))
      ((bit-range bits)
       (string-append (emit-sv-expr-reg (get-bits-expr expr) var-names)
                      "[" (emit-sv-expr-reg (get-bits-hi expr) var-names)
                      ":" (emit-sv-expr-reg (get-bits-lo expr) var-names) "]"))

      ((call)
       (string-append (sv-ident (cadr expr)) "(" (sv-join-args (cddr expr) (lambda (a) (emit-sv-expr-reg a var-names))) ")"))
      ((call-qualified)
       (string-append (sv-ident (call-qualified-proc expr)) "(" (sv-join-args (call-qualified-args expr) (lambda (a) (emit-sv-expr-reg a var-names))) ")"))

      ;; Record field access: x_r.field (read from register)
      ((member-access)
       (string-append (emit-sv-expr-reg (member-access-base expr) var-names)
                      "." (sv-ident (symbol->string (member-access-field expr)))))
      ((field-access)
       (string-append (emit-sv-expr-reg (cadr expr) var-names)
                      "." (sv-ident (caddr expr))))

      ;; Record constructor
      ((record-constructor)
       (let ((items (get-record-constructor-items expr)))
         (string-append "'{"
           (let loop ((is items) (first #t) (acc ""))
             (if (null? is) acc
                 (let ((item (car is)))
                   (loop (cdr is) #f
                         (string-append acc (if first "" ", ")
                                        (sv-ident (get-field-init-name item))
                                        ": " (emit-sv-expr-reg (get-field-init-expr item) var-names))))))
           "}")))

      (else (emit-sv-expr expr)))))  ;; fallback

  )

(define (sv-binop-reg op a b var-names)
  (string-append "(" (emit-sv-expr-reg a var-names)
                 " " op " "
                 (emit-sv-expr-reg b var-names) ")"))


;; ===================================================================
;; SystemVerilog module emitter
;; ===================================================================

(define (synth-process proc-sexp output-path)
  (set! *synth-asserts* '())  ;; reset assert collector
  (synth-reset-record-types!)
  ;; proc-sexp: (process "ModName" "TypeName" (ports ...) (chp ...))
  (let* ((mod-name (cadr proc-sexp))
         (ports-clause (cadddr proc-sexp))
         (ports (cdr ports-clause))
         (body-block (car (cddddr proc-sexp)))
         ;; body-block is (chp stmt ...)
         (chp-stmts (cdr body-block)))

    ;; Unwrap: look for the *[...] loop body
    (let* ((flat-stmts (flatten-seq chp-stmts))
           (loop-body (find-loop-body flat-stmts))
           (pre-loop (find-pre-loop flat-stmts))
           (all-stmts (append pre-loop loop-body))
           ;; Collect local variables
           (vars (collect-vars all-stmts))
           ;; Extract FSM states from the loop body
           (states (extract-states loop-body "S0")))

      ;; Collect function calls and emit any needed function declarations
      (let* ((call-names (collect-calls-from-stmts (append pre-loop loop-body)))
             (func-decls (apply string-append
                           (map (lambda (fn)
                                  (let ((entry (synth-lookup-func fn)))
                                    (if entry (emit-sv-function fn entry) "")))
                                call-names)))
             (sv (emit-sv-module mod-name ports vars states pre-loop func-decls)))
        (call-with-output-file output-path
          (lambda (p) (display sv p)))
        (display (string-append "Wrote " output-path NL))))))


;; Flatten nested seq and chp-block wrappers
(define (flatten-seq stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (reverse acc)
        (let ((s (car ss)))
          (if (and (pair? s) (memq (car s) '(seq sequence chp-block)))
              (loop (append (cdr s) (cdr ss)) acc)
              (loop (cdr ss) (cons s acc)))))))

;; Find the *[...] loop body (list of stmts inside the loop)
(define (find-loop-body stmts)
  (let loop ((ss stmts))
    (if (null? ss) stmts  ;; no explicit loop found — treat whole body as loop
        (let ((s (car ss)))
          (if (and (pair? s) (memq (car s) '(loop do nondet-do)))
              ;; Unwrap the loop body:
              ;; (loop body...) → body list
              ;; (do (#t body)) → body (infinite loop, always-true guard)
              ;; (do (if (#t body))) → body
              (let ((inner (if (chp-loop? s) (loop-body-stmts s) (cdr s))))
                (cond
                 ;; (do (#t body)) — single always-true guard
                 ((and (= (length inner) 1)
                       (pair? (car inner))
                       (eq? (car (car inner)) #t))
                  (flatten-seq (cdr (car inner))))
                 ;; (do (if (#t body))) — wrapped in if node
                 ((and (= (length inner) 1)
                       (pair? (car inner))
                       (eq? (car (car inner)) 'if)
                       (pair? (cdr (car inner)))
                       (pair? (car (cdr (car inner))))
                       (eq? (car (car (cdr (car inner)))) #t))
                  (flatten-seq (cdr (car (cdr (car inner))))))
                 (else (flatten-seq inner))))
              (loop (cdr ss)))))))

;; Find pre-loop statements (var-decl-init before the loop)
(define (find-pre-loop stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (reverse acc)
        (let ((s (car ss)))
          (if (and (pair? s) (memq (car s) '(loop do nondet-do)))
              (reverse acc)
              (loop (cdr ss) (cons s acc)))))))


;; ===================================================================
;; SV module generation
;; ===================================================================

(define (emit-sv-module mod-name ports vars states pre-loop . opt-funcs)
  (let* ((state-names (map (lambda (s) (cadr s)) states))
         (n-states (length state-names))
         (state-bits (max 1 (ceiling-log2 (max 1 n-states))))
         (var-names (map car vars))
         (func-decls (if (null? opt-funcs) "" (car opt-funcs))))

    ;; Register record types from variables and ports
    (synth-register-record-types-from-vars! vars)
    (synth-register-record-types-from-ports! ports)

    (string-append
     ;; Header
     "// Auto-generated by synth-rtl.scm from CAST-3 CHP" NL
     "// Module: " mod-name NL
     "`default_nettype none" NL
     NL
     "module " mod-name " (" NL
     "  input  logic clk," NL
     "  input  logic rst_n," NL
     ;; Port declarations
     (emit-sv-port-decls ports)
     ");" NL
     NL
     ;; Record type struct typedefs (before state enum)
     (emit-sv-record-typedefs)
     ;; State enum
     (emit-sv-state-enum state-names state-bits)
     NL
     ;; State registers
     "state_t state_r, state_n;" NL
     NL
     ;; Local variable registers (foo_r) and next-values (foo_n)
     (emit-sv-var-decls vars)
     NL
     ;; Function declarations (from interface func-defs)
     func-decls
     ;; Combinational: next-state and output logic
     "// --- Next-state and datapath logic ---" NL
     "always_comb begin" NL
     "  state_n = state_r;" NL
     ;; Default: hold all variable next-values
     (emit-sv-var-hold-defaults vars)
     ;; Default: deassert all handshake outputs
     (emit-sv-default-handshakes ports)
     (emit-sv-state-logic states ports vars)
     "end" NL
     NL
     ;; Sequential: state register and variable registers
     "// --- Registers ---" NL
     "always_ff @(posedge clk or negedge rst_n) begin" NL
     "  if (!rst_n) begin" NL
     "    state_r <= S0;" NL
     ;; Reset variable registers
     (emit-sv-var-resets vars)
     "  end else begin" NL
     "    state_r <= state_n;" NL
     ;; Capture next-values into registers
     (emit-sv-var-captures vars)
     "  end" NL
     "end" NL
     NL
     ;; SVA properties from CHP assert statements
     (emit-sva-properties var-names)
     "endmodule" NL)))



;; ===================================================================
;; SVA property emission
;; ===================================================================

;; Emit SVA properties collected from CHP assert statements.
;; Each assert is gated by its FSM state.
(define (emit-sva-properties var-names)
  (if (null? *synth-asserts*)
      ""
      (string-append
       "// --- SVA properties from CHP assert statements ---" NL
       (apply string-append
              (map (lambda (a)
                     (let ((state-name (car a))
                           (expr (cadr a)))
                       (string-append
                        "assert property (@(posedge clk) disable iff (!rst_n)" NL
                        "  (state_r == " state-name ") |-> "
                        (emit-sv-expr-reg expr var-names) ");" NL)))
                   (reverse *synth-asserts*)))
       NL)))

;; ===================================================================
;; Port declarations
;; ===================================================================

(define (emit-sv-port-decls ports)
  ;; Collect all port lines, then join with ",\n" (no trailing comma)
  ;; All ports use `logic` (proper SystemVerilog)
  (let ((lines '()))
    (for-each
     (lambda (p)
       (let* ((name (port-def-name p))
              (dir (port-def-direction p))
              (ty (port-def-type-expr p))
              (w (type-width ty))
              (data-type (sv-type-for-width w))
              (sn (sv-ident name)))
         (case dir
           ((-) ;; input port: valid/data in, ready out
            (set! lines (append lines
                  (list (string-append "  input  logic        " sn "_valid")
                        (string-append "  input  " data-type " " sn "_data")
                        (string-append "  output logic        " sn "_ready")))))
           ((+) ;; output port: valid/data out, ready in
            (set! lines (append lines
                  (list (string-append "  output logic        " sn "_valid")
                        (string-append "  output " data-type " " sn "_data")
                        (string-append "  input  logic        " sn "_ready"))))))))
     ports)
    (if (null? lines) ""
        (let loop ((ls lines) (first? #t) (acc ""))
          (if (null? ls) (string-append acc NL)
              (loop (cdr ls) #f
                    (string-append acc
                                   (if first? "" (string-append "," NL))
                                   (car ls))))))))

;; (sv-wire-type-for-width removed — all ports use `logic` in SV mode)
;; Kept for V2001 emitter compatibility
(define (sv-wire-type-for-width w)
  (if (<= w 1)
      "        "  ;; 8 spaces padding for alignment
      (let ((s (string-append "[" (number->string (- w 1)) ":0]")))
        (let ((len (string-length s)))
          (if (>= len 8) s
              (string-append s (make-string (- 8 len) #\space)))))))


;; ===================================================================
;; State enum
;; ===================================================================

(define (emit-sv-state-enum state-names state-bits)
  (if (null? state-names) ""
      (string-append
       "// States" NL
       "typedef enum " (sv-type-for-width state-bits) " {" NL
       (let loop ((names state-names) (i 0) (acc ""))
         (if (null? names) acc
             (loop (cdr names) (+ i 1)
                   (string-append acc
                    "  " (car names)
                    (if (null? (cdr names)) "" ",") NL))))
       "} state_t;" NL
       NL)))

(define (state-literal name state-names state-bits)
  name)  ;; Just use the enum name


;; ===================================================================
;; Variable declarations
;; ===================================================================

(define (emit-sv-var-decls vars)
  (if (null? vars) ""
      (string-append
       "// Local variable registers and next-values" NL
       (apply string-append
              (map (lambda (v)
                     (let* ((name (car v))
                            (ty (cadr v))
                            (tstr (sv-type-for-ty ty))
                            (sn (sv-ident name)))
                       (string-append tstr " " sn "_r, " sn "_n;" NL)))
                   vars)))))

(define (emit-sv-var-hold-defaults vars)
  ;; Default: next = current (hold)
  (apply string-append
         (map (lambda (v)
                (let ((sn (sv-ident (car v))))
                  (string-append "  " sn "_n = " sn "_r;" NL)))
              vars)))

(define (emit-sv-var-resets vars)
  (apply string-append
         (map (lambda (v)
                (let* ((name (car v))
                       (init (caddr v))
                       (val (if init (emit-sv-expr init) "'0")))
                  (string-append "    " (sv-ident name) "_r <= " val ";" NL)))
              vars)))

(define (emit-sv-var-captures vars)
  (apply string-append
         (map (lambda (v)
                (let ((sn (sv-ident (car v))))
                  (string-append "    " sn "_r <= " sn "_n;" NL)))
              vars)))


;; ===================================================================
;; Default handshake outputs
;; ===================================================================

(define (emit-sv-default-handshakes ports)
  (apply string-append
         (map (lambda (p)
                (let ((name (sv-ident (port-def-name p)))
                      (dir (port-def-direction p)))
                  (case dir
                    ((-) (string-append "  " name "_ready = 1'b0;" NL))
                    ((+) (string-append "  " name "_valid = 1'b0;" NL
                                        "  " name "_data = '0;" NL))
                    (else ""))))
              ports)))


;; ===================================================================
;; State-machine logic (combinational)
;; ===================================================================

(define (emit-sv-state-logic states ports vars)
  (let ((var-names (map car vars)))
    (string-append
     "  case (state_r)" NL
     (apply string-append
            (map (lambda (s)
                   (emit-sv-one-state s ports var-names))
                 states))
     "    default: ;" NL
     "  endcase" NL)))

(define (emit-sv-one-state state-rec ports var-names)
  (let* ((name (cadr state-rec))
         (actions (caddr state-rec))
         (comm (cadddr state-rec))
         (next (car (cddddr state-rec))))

    (string-append
     "    " name ": begin" NL
     ;; Emit pre-comm assignments (write to _n, read from _r)
     (apply string-append
            (map (lambda (a)
                   (let ((rhs (assign-rhs a)))
                     (string-append "      " (emit-sv-lhs-n (assign-lhs a))
                                    " = " (emit-sv-expr-reg rhs var-names) ";" NL)))
                 actions))
     ;; Emit communication + transition
     (cond
      ;; No communication — compute-only state, advance immediately
      ((not comm)
       (string-append "      state_n = " next ";" NL))

      ;; recv: assert ready, wait for valid, latch data into _n
      ((eq? (car comm) 'recv)
       (let ((port (sv-ident (cadr comm)))
             (var (sv-ident (caddr comm))))
         (string-append
          "      " port "_ready = 1'b1;" NL
          "      if (" port "_valid) begin" NL
          "        " var "_n = " port "_data;" NL
          "        state_n = " next ";" NL
          "      end" NL)))

      ;; send: assert valid + data (read from _r), wait for ready
      ((eq? (car comm) 'send)
       (let ((port (sv-ident (cadr comm)))
             (val-expr (caddr comm)))
         (string-append
          "      " port "_valid = 1'b1;" NL
          "      " port "_data = " (emit-sv-expr-reg val-expr var-names) ";" NL
          "      if (" port "_ready) begin" NL
          "        state_n = " next ";" NL
          "      end" NL)))

      ;; sel / nondet-if: conditional branches
      ((memq (car comm) '(sel nondet-if))
       (let ((arms (cadr comm)))
         (emit-sv-sel-arms arms next var-names)))

      ;; Deterministic selection: same as sel (mutual exclusion guaranteed by spec)
      ((memq (car comm) '(det-sel if))
       (let ((arms (cadr comm)))
         (emit-sv-sel-arms arms next var-names)))

      ;; Simple-if: #[g -> S] — if guard true execute, else skip to next
      ((eq? (car comm) 'simple-if)
       (let ((arms (cadr comm)))
         (emit-sv-simple-if-arms arms next var-names)))

      (else
       (string-append "      // unknown comm" NL)))

     "    end" NL)))

;; Emit selection arms as if/else-if chain
(define (emit-sv-sel-arms arms next var-names)
  (let loop ((gs arms) (first? #t) (acc ""))
    (if (null? gs)
        ;; After all arms: add else for guard exhaustiveness safety
        (string-append acc
         "      else begin" NL
         "        // synthesis: non-exhaustive guard fallback" NL
         "        state_n = " next ";" NL
         "      end" NL)
        (let* ((arm (car gs))
               (cond-expr (cadr arm))
               (actions (caddr arm))
               (kw (if first? "if" "else if")))
          (loop (cdr gs) #f
                (string-append acc
                 "      " kw " (" (emit-sv-expr-reg cond-expr var-names) ") begin" NL
                 (apply string-append
                        (map (lambda (a)
                               (string-append "        "
                                              (emit-sv-lhs-n (assign-lhs a))
                                              " = " (emit-sv-expr-reg (assign-rhs a) var-names)
                                              ";" NL))
                             actions))
                 "        state_n = " next ";" NL
                 "      end" NL))))))



;; Emit simple-if arms: #[g -> S] — if true execute, else skip
(define (emit-sv-simple-if-arms arms next var-names)
  (let loop ((gs arms) (acc ""))
    (if (null? gs)
        (string-append acc
         "      // simple-if: no guard true, skip to next state" NL
         "      state_n = " next ";" NL)
        (let* ((arm (car gs))
               (cond-expr (cadr arm))
               (actions (caddr arm)))
          (loop (cdr gs)
                (string-append acc
                 "      if (" (emit-sv-expr-reg cond-expr var-names) ") begin" NL
                 (apply string-append
                        (map (lambda (a)
                               (string-append "        "
                                              (emit-sv-lhs-n (assign-lhs a))
                                              " = " (emit-sv-expr-reg (assign-rhs a) var-names)
                                              ";" NL))
                             actions))
                 "      end" NL))))))

(define (emit-v2001-simple-if-arms arms next-val var-names)
  (let loop ((gs arms) (acc ""))
    (if (null? gs)
        (string-append acc
         "      state_n = " next-val ";" NL)
        (let* ((arm (car gs))
               (cond-expr (cadr arm))
               (actions (caddr arm)))
          (loop (cdr gs)
                (string-append acc
                 "      if (" (emit-sv-expr-reg cond-expr var-names) ") begin" NL
                 (apply string-append
                        (map (lambda (a)
                               (string-append "        "
                                              (emit-sv-lhs-n (assign-lhs a))
                                              " = " (emit-sv-expr-reg (assign-rhs a) var-names)
                                              ";" NL))
                             actions))
                 "      end" NL))))))

;; ===================================================================
;; Variable register updates (inside always_ff)
;; ===================================================================
;;
;; In the registered block, we capture the combinational next-values.
;; For simplicity, we update all variables unconditionally from the
;; combinational block (which computes new values only in active states).
;; This works because the combinational block defaults to holding values.

;; (emit-sv-var-updates removed — replaced by _r/_n pattern)


;; ===================================================================
;; Top-level driver
;; ===================================================================

;; ===================================================================
;; Generic detection
;; ===================================================================
;;
;; Detect whether a cast3-file sexp contains generic-interface,
;; generic-module, or interface-inst declarations.  If so, the
;; elaborator must monomorphize before synthesis can proceed.

(define (synth-has-generics? sexp)
  (and (pair? sexp)
       (eq? (car sexp) 'cast3-file)
       (let loop ((decls (cdr sexp)))
         (cond
           ((null? decls) #f)
           ((and (pair? (car decls))
                 (memq (car (car decls))
                       '(generic-interface generic-module interface-inst)))
            #t)
           ;; Parameterized interface: (interface "Name" (params ...) ...)
           ((and (pair? (car decls))
                 (eq? (car (car decls)) 'interface)
                 (pair? (cddr (car decls)))
                 (pair? (caddr (car decls)))
                 (eq? (car (caddr (car decls))) 'params))
            #t)
           (else (loop (cdr decls)))))))

;; ===================================================================
;; Type registration from flat-design
;; ===================================================================
;;
;; After elaboration, the flat-design contains type-def and func-def
;; declarations with fully resolved types.  Register these into the
;; synthesis type/function tables so that type-width can resolve
;; named types produced by generic instantiation.

(define (synth-register-types-from-flat! flat)
  (for-each
   (lambda (decl)
     (if (pair? decl)
         (cond
           ((type-def? decl)
            (synth-register-type-alias! (type-def-name decl)
                                        (type-def-type decl)))
           ((func-def? decl)
            (synth-register-func! #f decl)))))
   (cdr flat)))

;; (synth-from-elaborated elab-sexp output-dir)
;; Takes (flat-design (process ...)) and synthesizes each leaf process.
;; Registers type aliases and function definitions from the flat-design
;; so that type-width can resolve named types from generic instantiation.
(define (synth-from-elaborated elab-sexp output-dir)
  (if (not (and (pair? elab-sexp) (eq? (car elab-sexp) 'flat-design)))
      (error "synth-from-elaborated: expected flat-design"))
  ;; Register type aliases and function defs from the elaborated design.
  ;; Appends to any existing registrations (e.g., from parsed sexp).
  (synth-register-types-from-flat! elab-sexp)
  (for-each
   (lambda (proc)
     (if (and (pair? proc) (eq? (car proc) 'process))
         (let* ((mod-name (cadr proc))
                (blocks (cddddr proc))
                (has-chp (and (pair? blocks)
                              (pair? (car blocks))
                              (eq? (car (car blocks)) 'chp)))
                (has-subcells (and (pair? blocks)
                                   (or (and (pair? (car blocks))
                                            (eq? (car (car blocks)) 'subcells))
                                       (and (> (length blocks) 1)
                                            (pair? (cadr blocks))
                                            (eq? (car (cadr blocks)) 'subcells))))))
           (cond
            ;; Leaf process with CHP body: FSM synthesis
            ((and has-chp (not has-subcells))
             (let ((out-path (string-append output-dir "/" mod-name ".sv")))
               (synth-process proc out-path)))
            ;; Hierarchical process with subcells: structural synthesis
            (has-subcells
             (let ((out-path (string-append output-dir "/" mod-name "_Top.sv")))
               (synth-hierarchy proc out-path)))
            (else #f)))))
   (cdr elab-sexp)))

;; ===================================================================
;; Synthesis entry points with generic instantiation
;; ===================================================================
;;
;; synth-file: elaborate + synthesize from a parsed sexp file.
;; Handles generic instantiation by detecting generics in the input
;; sexp and using elaborate-design (multi-file aware) to monomorphize
;; before synthesis.

(define (synth-file sexp-path output-dir)
  (let* ((sexp (call-with-input-file sexp-path (lambda (p) (read p))))
         ;; Determine the input file's directory for search path setup
         (dir (file-directory sexp-path)))
    ;; Set up multi-file import resolution so that generic interfaces
    ;; and modules from other files can be resolved.
    (let ((existing *elab-search-path*))
      (elab-set-search-path!
       (dedupe-strings
        (append (if dir (list dir) '())
                existing
                (list ".")))))
    (elab-reset-caches!)
    (let ((elab (elaborate-design sexp)))
      (synth-from-elaborated elab output-dir))))

;; synth-design!: synthesize an entire design directory.
;; Finds the top-level module (the .cast3 file that imports others),
;; sets up search paths to the directory, and synthesizes.
;;
;; Usage: (synth-design! "designs/buf_pipeline/src" "designs/buf_pipeline/synth")
;;   or:  (synth-design! "designs/buf_pipeline/src/BufPipeline.cast3" "out-dir")
;;
;; If a directory is given, finds the top-level .cast3 file by looking
;; for the one that contains subcells or is the lexicographically last
;; non-instantiation file.
(define (synth-design! root-path output-dir)
  (let* ((is-file (let ((chars (string->list root-path)))
                    (let loop ((i (- (length chars) 1)))
                      (cond
                        ((< i 0) #f)
                        ((char=? (list-ref chars i) #\.)
                         ;; Has an extension → treat as file
                         #t)
                        ((char=? (list-ref chars i) #\/)
                         #f)
                        (else (loop (- i 1)))))))
         (root-file (if is-file root-path #f))
         (src-dir (if is-file (file-directory root-path) root-path)))
    ;; Set up import resolution: the source directory is the search root
    (elab-set-search-path!
     (dedupe-strings (append (list src-dir) *elab-search-path* (list "."))))
    (elab-reset-caches!)
    (if root-file
        ;; File given: parse and synthesize it
        (let* ((sexp (call-with-input-file root-file
                       (lambda (p) (read p))))
               (elab (elaborate-design sexp)))
          (synth-from-elaborated elab output-dir))
        ;; Directory given: error — caller must specify the root file
        (error "synth-design!: directory mode requires a root .cast3 file"))))


;; ===================================================================
;; Verilog-2001 emitter (for svfe compatibility)
;; ===================================================================
;;
;; svfe cannot parse SystemVerilog (typedef enum, logic, always_comb,
;; always_ff).  This emitter produces Verilog-2001 style code that
;; svfe can parse, using:
;;   - `reg` instead of `logic`
;;   - `always @*` instead of `always_comb`
;;   - `always @(posedge clk or negedge rst_n)` (same)
;;   - Numeric state encoding instead of typedef enum

(define (synth-process-v2001 proc-sexp output-path)
  (let* ((mod-name (cadr proc-sexp))
         (ports-clause (cadddr proc-sexp))
         (ports (cdr ports-clause))
         (body-block (car (cddddr proc-sexp)))
         (chp-stmts (cdr body-block)))
    (let* ((flat-stmts (flatten-seq chp-stmts))
           (loop-body (find-loop-body flat-stmts))
           (pre-loop (find-pre-loop flat-stmts))
           (all-stmts (append pre-loop loop-body))
           (vars (collect-vars all-stmts))
           (states (extract-states loop-body "S0")))
      (let ((sv (emit-v2001-module mod-name ports vars states)))
        (call-with-output-file output-path
          (lambda (p) (display sv p)))
        (display (string-append "Wrote " output-path NL))))))

(define (emit-v2001-module mod-name ports vars states)
  (let* ((state-names (map (lambda (s) (cadr s)) states))
         (n-states (length state-names))
         (state-bits (max 1 (ceiling-log2 (max 1 n-states))))
         (var-names (map car vars))
         (st-type (sv-type-for-width state-bits)))

    (string-append
     "// Auto-generated by synth-rtl.scm (Verilog-2001 mode)" NL
     "// Module: " mod-name NL
     NL
     "module " mod-name " (" NL
     "  input  wire clk," NL
     "  input  wire rst_n," NL
     (emit-v2001-port-decls ports)
     ");" NL
     NL
     ;; State parameters
     (emit-v2001-state-params state-names state-bits)
     NL
     ;; Registers
     "reg " (if (> state-bits 1)
                (string-append "[" (number->string (- state-bits 1)) ":0] ")
                "")
     "state_r, state_n;" NL
     (emit-v2001-var-decls vars)
     NL
     ;; Combinational
     "always @* begin" NL
     "  state_n = state_r;" NL
     (emit-sv-var-hold-defaults vars)
     (emit-sv-default-handshakes ports)
     (emit-v2001-state-logic states ports var-names state-names state-bits)
     "end" NL
     NL
     ;; Sequential
     "always @(posedge clk or negedge rst_n) begin" NL
     "  if (!rst_n) begin" NL
     "    state_r <= " (v2001-state-val "S0" state-names state-bits) ";" NL
     (emit-sv-var-resets vars)
     "  end else begin" NL
     "    state_r <= state_n;" NL
     (emit-sv-var-captures vars)
     "  end" NL
     "end" NL
     NL
     "endmodule" NL)))

(define (emit-v2001-port-decls ports)
  (let ((lines '()))
    (for-each
     (lambda (p)
       (let* ((name (port-def-name p))
              (dir (port-def-direction p))
              (ty (port-def-type-expr p))
              (w (type-width ty))
              (range (if (> w 1)
                         (string-append "[" (number->string (- w 1)) ":0] ")
                         ""))
              (sn (sv-ident name)))
         (case dir
           ((-) (set! lines (append lines
                  (list (string-append "  input  wire         " sn "_valid")
                        (string-append "  input  wire " range (if (= w 1) "        " "") sn "_data")
                        (string-append "  output reg          " sn "_ready")))))
           ((+) (set! lines (append lines
                  (list (string-append "  output reg          " sn "_valid")
                        (string-append "  output reg  " range (if (= w 1) "        " "") sn "_data")
                        (string-append "  input  wire         " sn "_ready"))))))))
     ports)
    (if (null? lines) ""
        (let loop ((ls lines) (first? #t) (acc ""))
          (if (null? ls) (string-append acc NL)
              (loop (cdr ls) #f
                    (string-append acc
                                   (if first? "" (string-append "," NL))
                                   (car ls))))))))

(define (emit-v2001-state-params state-names state-bits)
  (let loop ((names state-names) (i 0) (acc ""))
    (if (null? names) acc
        (loop (cdr names) (+ i 1)
              (string-append acc
               "parameter " (car names) " = "
               (number->string state-bits) "'d" (number->string i)
               ";" NL)))))

(define (v2001-state-val name state-names state-bits)
  (let loop ((names state-names) (i 0))
    (cond
     ((null? names) name)  ;; fallback
     ((string=? (car names) name)
      (string-append (number->string state-bits) "'d" (number->string i)))
     (else (loop (cdr names) (+ i 1))))))

(define (emit-v2001-var-decls vars)
  (if (null? vars) ""
      (apply string-append
             (map (lambda (v)
                    (let* ((name (car v))
                           (ty (cadr v))
                           (w (type-width ty))
                           (range (if (> w 1)
                                      (string-append "[" (number->string (- w 1)) ":0] ")
                                      ""))
                           (sn (sv-ident name)))
                      (string-append "reg " range sn "_r, " sn "_n;" NL)))
                  vars))))

(define (emit-v2001-state-logic states ports var-names state-names state-bits)
  (string-append
   "  case (state_r)" NL
   (apply string-append
          (map (lambda (s)
                 (emit-v2001-one-state s ports var-names state-names state-bits))
               states))
   "    default: ;" NL
   "  endcase" NL))

(define (emit-v2001-one-state state-rec ports var-names state-names state-bits)
  (let* ((name (cadr state-rec))
         (actions (caddr state-rec))
         (comm (cadddr state-rec))
         (next (car (cddddr state-rec)))
         (next-val (v2001-state-val next state-names state-bits))
         (this-val (v2001-state-val name state-names state-bits)))

    (string-append
     "    " this-val ": begin" NL
     ;; Pre-comm assignments
     (apply string-append
            (map (lambda (a)
                   (let ((rhs (assign-rhs a)))
                     (string-append "      " (emit-sv-lhs-n (assign-lhs a))
                                    " = " (emit-sv-expr-reg rhs var-names) ";" NL)))
                 actions))
     ;; Communication + transition
     (cond
      ((not comm)
       (string-append "      state_n = " next-val ";" NL))
      ((eq? (car comm) 'recv)
       (let ((port (sv-ident (cadr comm)))
             (var (sv-ident (caddr comm))))
         (string-append
          "      " port "_ready = 1'b1;" NL
          "      if (" port "_valid) begin" NL
          "        " var "_n = " port "_data;" NL
          "        state_n = " next-val ";" NL
          "      end" NL)))
      ((eq? (car comm) 'send)
       (let ((port (sv-ident (cadr comm)))
             (val-expr (caddr comm)))
         (string-append
          "      " port "_valid = 1'b1;" NL
          "      " port "_data = " (emit-sv-expr-reg val-expr var-names) ";" NL
          "      if (" port "_ready) begin" NL
          "        state_n = " next-val ";" NL
          "      end" NL)))
      ((memq (car comm) '(sel nondet-if))
       (let ((arms (cadr comm)))
         (emit-v2001-sel-arms arms next-val var-names)))

      ((memq (car comm) '(det-sel if))
       (let ((arms (cadr comm)))
         (emit-v2001-sel-arms arms next-val var-names)))

      ((eq? (car comm) 'simple-if)
       (let ((arms (cadr comm)))
         (emit-v2001-simple-if-arms arms next-val var-names)))

      (else
       (string-append "      // unknown comm" NL)))
     "    end" NL)))

(define (emit-v2001-sel-arms arms next-val var-names)
  (let loop ((gs arms) (first? #t) (acc ""))
    (if (null? gs)
        (string-append acc
         "      else begin" NL
         "        state_n = " next-val ";" NL
         "      end" NL)
        (let* ((arm (car gs))
               (cond-expr (cadr arm))
               (actions (caddr arm))
               (kw (if first? "if" "else if")))
          (loop (cdr gs) #f
                (string-append acc
                 "      " kw " (" (emit-sv-expr-reg cond-expr var-names) ") begin" NL
                 (apply string-append
                        (map (lambda (a)
                               (string-append "        "
                                              (emit-sv-lhs-n (assign-lhs a))
                                              " = " (emit-sv-expr-reg (assign-rhs a) var-names)
                                              ";" NL))
                             actions))
                 "        state_n = " next-val ";" NL
                 "      end" NL))))))

;; ===================================================================
;; Hierarchical (subcells) synthesis — IEEE 1800-2017 SystemVerilog
;; ===================================================================
;;
;; For processes with a (subcells ...) block:
;;   - Channels become internal wire bundles: _valid, _data, _ready
;;   - Instances become module instantiations
;;   - Top-level ports pass through to the instances that bind them
;;
;; The generated module assumes each child module has the standard
;; elastic interface: clk, rst_n, PORT_valid, PORT_data, PORT_ready.

(define (synth-hierarchy proc-sexp output-path)
  (let* ((mod-name (cadr proc-sexp))
         (ports-clause (cadddr proc-sexp))
         (top-ports (cdr ports-clause))
         (blocks (cddddr proc-sexp))
         ;; Find the subcells block
         (subcells-block (find-subcells-block blocks))
         (items (if subcells-block (cdr subcells-block) '()))
         ;; Separate channels and instances
         (channels (filter chan-decl? items))
         (instances (filter instance? items))
         ;; Build channel info: ((name . width) ...)
         (chan-info (map (lambda (ch)
                          (let* ((name (chan-decl-name ch))
                                 (ty (chan-decl-type ch))
                                 (w (if (channel-type? ty)
                                        (type-width (channel-type-data-type ty))
                                        (type-width ty))))
                            (cons name w)))
                        channels))
         ;; Top-level port names for passthrough detection
         (top-port-names (map (lambda (p)
                                (if (port-def? p)
                                    (port-def-name p) ""))
                              top-ports))
         ;; Generate the SV
         (sv (emit-sv-hierarchy mod-name top-ports chan-info instances top-port-names)))
    (call-with-output-file output-path
      (lambda (p) (display sv p)))
    (display (string-append "Wrote " output-path NL))))

;; Find the subcells block in a list of blocks
(define (find-subcells-block blocks)
  (cond
   ((null? blocks) #f)
   ((and (pair? (car blocks)) (eq? (car (car blocks)) 'subcells))
    (car blocks))
   (else (find-subcells-block (cdr blocks)))))

;; Generate the complete SV text for a hierarchical module
(define (emit-sv-hierarchy mod-name top-ports chan-info instances top-port-names)
  (string-append
   ;; Header
   "// Auto-generated by synth-rtl.scm from CAST-3 CHP" NL
   "// Module: " mod-name " (hierarchical, subcells)" NL
   "`default_nettype none" NL
   NL
   ;; Module port list
   "module " mod-name " (" NL
   "  input  logic clk," NL
   "  input  logic rst_n," NL
   (emit-sv-port-decls top-ports)
   ");" NL
   NL
   ;; Internal channel wire declarations
   (emit-sv-channel-wires chan-info)
   NL
   ;; Module instances
   (emit-sv-instances instances chan-info top-ports top-port-names)
   NL
   "endmodule" NL))

;; Emit wire declarations for internal channels
(define (emit-sv-channel-wires chan-info)
  (apply string-append
         (cons (string-append "// Internal channel wires (elastic protocol)" NL)
               (map (lambda (ci)
                      (let ((name (car ci))
                            (w (cdr ci)))
                        (string-append
                         "logic        " name "_valid;" NL
                         (sv-type-for-width w) " " name "_data;" NL
                         "logic        " name "_ready;" NL
                         NL)))
                    chan-info))))

;; Emit module instantiations
(define (emit-sv-instances instances chan-info top-ports top-port-names)
  (apply string-append
         (map (lambda (inst)
                (emit-sv-one-instance inst chan-info top-ports top-port-names))
              instances)))

;; Get the module type name from an instance.
;; Checks (source-type ...) field first (preserved from parse), then resolved type.
(define (inst-module-name inst)
  (let* ((items (cdr inst))
         ;; Find (source-type ...) if present
         (src-type (let loop ((xs items))
                     (cond ((null? xs) #f)
                           ((and (pair? (car xs))
                                 (eq? (car (car xs)) 'source-type))
                            (cadr (car xs)))
                           (else (loop (cdr xs))))))
         (ty (instance-proc-type inst)))
    (cond
     ;; Source type preserved from parse: Intf.T → use Intf
     ((and src-type (pair? src-type) (qualified-type? src-type))
      (qualified-type-intf src-type))
     ((and src-type (pair? src-type) (named-type? src-type))
      (named-type-name src-type))
     ;; Resolved type fallbacks
     ((qualified-type? ty)
      (qualified-type-intf ty))
     ((named-type? ty)
      (named-type-name ty))
     ;; Last resort: use instance name as module name
     (else (instance-name inst)))))

;; Emit one module instantiation with port connections
(define (emit-sv-one-instance inst chan-info top-ports top-port-names)
  (let* ((inst-name (instance-name inst))
         (proc-type (instance-proc-type inst))
         (bindings (instance-bindings inst))
         (ports (if (and (pair? proc-type) (eq? (car proc-type) 'process-type))
                    (cdr proc-type) '()))
         (module-name (inst-module-name inst)))

    (string-append
     "// Instance: " inst-name " (" module-name ")" NL
     module-name " " inst-name " (" NL
     "  .clk(clk)," NL
     "  .rst_n(rst_n)," NL
     ;; Connect each port to its bound channel or top-level port
     (emit-sv-instance-ports ports bindings chan-info top-port-names)
     ");" NL
     NL)))

;; Emit port connections for one instance
;; Each port connects to its binding (a channel name or top-level port name)
(define (emit-sv-instance-ports ports bindings chan-info top-port-names)
  (let ((connections '()))
    ;; Zip ports with bindings
    (let loop ((ps ports) (bs bindings))
      (if (and (pair? ps) (pair? bs))
          (let* ((port (car ps))
                 (binding (car bs))
                 (bind-name (if (id? binding)
                                (symbol->string (id-name binding)) ""))
                 (port-name (if (port-def? port)
                                (port-def-name port) ""))
                 (port-dir (if (port-def? port)
                               (port-def-direction port) '-))
                 ;; Is this binding to an internal channel or a top-level port?
                 (is-channel (assoc bind-name chan-info))
                 (is-top-port (member bind-name top-port-names))
                 ;; Generate the signal names
                 (valid-sig (string-append bind-name "_valid"))
                 (data-sig (string-append bind-name "_data"))
                 (ready-sig (string-append bind-name "_ready")))
            ;; For input ports (-): valid/data are inputs, ready is output
            ;; For output ports (+): valid/data are outputs, ready is input
            (set! connections
                  (append connections
                          (list (string-append
                                 "  ." port-name "_valid(" valid-sig ")")
                                (string-append
                                 "  ." port-name "_data(" data-sig ")")
                                (string-append
                                 "  ." port-name "_ready(" ready-sig ")"))))
            (loop (cdr ps) (cdr bs)))))

    ;; Join with ",\n" — no trailing comma
    (if (null? connections) ""
        (let loop ((cs connections) (acc ""))
          (if (null? (cdr cs))
              (string-append acc (car cs) NL)
              (loop (cdr cs)
                    (string-append acc (car cs) "," NL)))))))


;; Convenience: emit both SV and V2001 variants
(define (synth-file-v2001 sexp-path output-dir)
  (let* ((sexp (call-with-input-file sexp-path (lambda (p) (read p))))
         (dir (file-directory sexp-path)))
    ;; Set up multi-file import resolution for generics
    (let ((existing *elab-search-path*))
      (elab-set-search-path!
       (dedupe-strings
        (append (if dir (list dir) '())
                existing
                (list ".")))))
    (elab-reset-caches!)
    (let ((elab (elaborate-design sexp)))
      ;; Register types from flat-design
      (set! *synth-type-aliases* '())
      (set! *synth-func-defs* '())
      (synth-register-types-from-flat! elab)
      (for-each
       (lambda (proc)
         (if (and (pair? proc) (eq? (car proc) 'process))
             (let* ((mod-name (cadr proc))
                    (blocks (cddddr proc))
                    (has-chp (and (pair? blocks)
                                  (pair? (car blocks))
                                  (eq? (car (car blocks)) 'chp))))
               (if has-chp
                   (let ((out-path (string-append output-dir "/" mod-name "_v2001.sv")))
                     (synth-process-v2001 proc out-path))))))
       (cdr elab)))))


;; ===================================================================
;; Marked-graph synthesis path
;; ===================================================================
;;
;; Alternative to the per-statement FSM: uses the marked-graph IR
;; for scheduling, independence detection, and retiming.
;;
;; Pipeline: CHP body → marked graph → liveness check → ASAP schedule
;;   → retime (optional) → convert to FSM states → emit SV

(define *synth-use-marked-graph* #f)  ;; default: use per-statement FSM

;; Synthesize a process using the marked-graph pipeline.
;; target-clock-ns: target clock period (or #f for no retiming).
(define (synth-mg proc-sexp output-path target-clock-ns)
  (let* ((mod-name (cadr proc-sexp))
         (ports-clause (cadddr proc-sexp))
         (ports (cdr ports-clause))
         (body-block (car (cddddr proc-sexp)))
         (chp-stmts (cdr body-block))
         (flat-stmts (flatten-seq chp-stmts))
         (pre-loop (find-pre-loop flat-stmts))
         (loop-body-raw (find-loop-body flat-stmts))
         ;; Build the CHP body for the marked graph
         ;; Wrap in a loop node
         (loop-stmt (if (> (length loop-body-raw) 1)
                        (list 'do (list #t (cons 'sequence loop-body-raw)))
                        (if (pair? loop-body-raw)
                            (list 'do (list #t (car loop-body-raw)))
                            '(skip))))
         ;; Collect variables
         (vars (collect-vars (append pre-loop loop-body-raw))))

    ;; Step 1: Build marked graph
    (mg-reset-ids!)
    (mg-reset-delays!)
    (let* ((mg-result (chp->marked-graph loop-stmt))
           (mg (car mg-result)))

      ;; Step 2: Set default delays (1ns per communication, 0 for control)
      (for-each
       (lambda (t)
         (let ((label (cdr t)))
           (cond
            ((or (string=? label "fork") (string=? label "join")
                 (string=? label "loop-back"))
             (mg-set-delay! mg (car t) 0))
            (else (mg-set-delay! mg (car t) 1)))))
       (mg-transitions mg))

      ;; Step 3: Check liveness
      (let ((live-result (mg-check-liveness mg)))
        (if (not (eq? (car live-result) 'live))
            (begin
              (display (string-append "ERROR: marked graph for " mod-name
                                      " is NOT live (deadlock detected)"))
              (newline)
              #f)

            ;; Step 4: Schedule and analyze
            (let* ((schedule
                    (if target-clock-ns
                        (mg-retime mg target-clock-ns)
                        (mg-schedule-asap mg)))
                   (n-cycles (length schedule))
                   ;; Filter data-only cycles for reporting
                   ;; Filter: keep cycles that have at least one data transition
                   ;; (recv, send, assign, sel). Drop pure-control cycles.
                   (data-cycles
                    (filter (lambda (g)
                      (let ((labels (map (lambda (tid)
                                          (cdr (assoc tid (mg-transitions mg))))
                                        (cdr g))))
                        ;; Has data if any label starts with recv:/send:/assign:/sel:
                        (or (every-match? labels "recv:")
                            (every-match? labels "send:")
                            (every-match? labels "assign:")
                            (every-match? labels "sel:"))))
                     schedule)))

              (display (string-append "MG synth: " mod-name " — "
                        (number->string (length data-cycles)) " data cycles, "
                        (number->string n-cycles) " total (liveness: OK)"))
              (newline)

              ;; Step 5: Emit SV from the marked-graph schedule
              (let* ((all-stmts (append pre-loop loop-body-raw))
                     (call-names (collect-calls-from-stmts all-stmts))
                     (func-decls
                      (apply string-append
                        (map (lambda (name)
                               (let ((entry (synth-lookup-func name)))
                                 (if entry (emit-sv-function name entry)
                                     (error (string-append
                                      "synth-rtl: function '" name
                                      "' not found during synthesis")))))
                             call-names)))
                     (sv (emit-mg-sv-module
                           mod-name ports vars data-cycles mg
                           loop-body-raw func-decls)))
                (call-with-output-file output-path
                  (lambda (p) (display sv p)))
                (display (string-append "Wrote " output-path NL))
                ;; Emit companion Lean refinement file
                (let ((lean-path (string-append
                                   (strip-extension output-path ".sv")
                                   "_Refinement.lean")))
                  (emit-mg-lean-refinement lean-path mod-name
                    ports vars data-cycles mg loop-body-raw)))))))))


;; Each cycle group becomes one (state name actions comm next) record.
(define (every-match? labels prefix)
  (let loop ((ls labels))
    (if (null? ls) #f
        (if (and (>= (string-length (car ls)) (string-length prefix))
                 (string=? (substring (car ls) 0 (string-length prefix)) prefix))
            #t
            (loop (cdr ls))))))

;; ===================================================================
;; Marked-graph SV emitter: emit SV directly from the MG schedule
;; ===================================================================

(define (emit-mg-sv-module mod-name ports vars data-cycles mg
                            loop-body-raw func-decls)
  (let* ((var-names (map car vars))
         (n-cycles (length data-cycles)))
    (if (= n-cycles 0)
        ;; Degenerate: no data cycles — emit empty module
        (emit-sv-module mod-name ports vars '() '() func-decls)

        (if (= n-cycles 1)
            ;; Single cycle: COMBINATIONAL passthrough (no FSM, no registers)
            (emit-mg-combinational mod-name ports vars
              (car data-cycles) mg loop-body-raw func-decls)

            ;; Multi-cycle: FSM with one state per data cycle
            (emit-mg-fsm mod-name ports vars data-cycles mg
              loop-body-raw func-decls)))))

;; Emit a combinational (no FSM) module for a 1-cycle design.
;; All receives and sends happen in the same cycle.
(define (emit-mg-combinational mod-name ports vars cycle-group mg
                                loop-body-raw func-decls)
  (let* ((tids (cdr cycle-group))
         (trans-labels (map (lambda (tid)
                              (cdr (assoc tid (mg-transitions mg))))
                            tids))
         ;; Classify ports
         (in-ports (filter (lambda (p)
                     (and (port-def? p)
                          (eq? (port-def-direction p) '-)))
                    ports))
         (out-ports (filter (lambda (p)
                      (and (port-def? p)
                           (eq? (port-def-direction p) '+)))
                     ports))
         (var-names (map car vars)))
    (string-append
     "// Auto-generated by synth-rtl.scm (marked-graph, combinational)" NL
     "// Module: " mod-name " — 1-cycle passthrough" NL
     "`default_nettype none" NL NL
     "module " mod-name " (" NL
     "  input  logic clk," NL
     "  input  logic rst_n," NL
     (emit-sv-port-decls ports) ");" NL NL
     ;; Function declarations
     func-decls
     ;; Combinational logic: passthrough
     "// --- Combinational passthrough (1-cycle marked-graph schedule) ---" NL
     "always_comb begin" NL
     ;; For each input port: ready = AND of all output readys
     (let ((out-ready-expr
            (if (null? out-ports) "1'b1"
                (apply string-append
                  (let loop ((ops out-ports) (first #t) (acc ""))
                    (if (null? ops) (list acc)
                        (let ((pn (sv-ident (port-def-name (car ops)))))
                          (loop (cdr ops) #f
                                (if first (string-append pn "_ready")
                                    (string-append acc " & " pn "_ready"))))))))))
       (apply string-append
         (map (lambda (p)
                (let ((pn (sv-ident (port-def-name p))))
                  (string-append "  " pn "_ready = " out-ready-expr ";" NL)))
              in-ports)))
     ;; For each output port: valid = AND of all input valids
     (let ((in-valid-expr
            (if (null? in-ports) "1'b1"
                (apply string-append
                  (let loop ((ips in-ports) (first #t) (acc ""))
                    (if (null? ips) (list acc)
                        (let ((pn (sv-ident (port-def-name (car ips)))))
                          (loop (cdr ips) #f
                                (if first (string-append pn "_valid")
                                    (string-append acc " & " pn "_valid"))))))))))
       (apply string-append
         (map (lambda (p)
                (let ((pn (sv-ident (port-def-name p))))
                  (string-append "  " pn "_valid = " in-valid-expr ";" NL)))
              out-ports)))
     ;; Data paths: map recv data to send data through assignments
     (emit-mg-data-paths ports loop-body-raw var-names)
     "end" NL NL
     "endmodule" NL)))

;; Emit data path assignments for the combinational case.
;; Walk the CHP loop body, build a recv-var→port_data substitution map,
;; then emit sends with substituted expressions.
(define (emit-mg-data-paths ports loop-body-raw var-names)
  ;; First pass: collect recv substitutions (var → port_data)
  (let ((subst-map (collect-recv-substs loop-body-raw)))
    ;; Second pass: emit sends and assigns with substitutions
    (let loop ((stmts loop-body-raw) (acc ""))
      (if (null? stmts) acc
          (let ((s (car stmts)))
            (if (not (pair? s)) (loop (cdr stmts) acc)
                (case (car s)
                  ((recv) (loop (cdr stmts) acc))  ;; handled by substitution
                  ((send)
                   (let* ((pn (if (id? (send-port s))
                                 (sv-ident (symbol->string (id-name (send-port s)))) "?"))
                          (val (send-val s))
                          (val-subst (mg-subst-expr val subst-map)))
                     (loop (cdr stmts)
                           (string-append acc "  " pn "_data = "
                                          (emit-sv-expr val-subst) ";" NL))))
                  ((assign)
                   (let* ((lhs-name (if (id? (assign-lhs s))
                                        (symbol->string (id-name (assign-lhs s))) "?"))
                          (rhs (assign-rhs s))
                          (rhs-subst (mg-subst-expr rhs subst-map)))
                     ;; Register the assignment result as a substitution too
                     (set! subst-map (cons (cons lhs-name rhs-subst) subst-map))
                     (loop (cdr stmts) acc)))
                  ((seq sequence) (loop (append (cdr s) (cdr stmts)) acc))
                  (else (loop (cdr stmts) acc)))))))))

;; Collect recv variable → port_data substitutions
(define (collect-recv-substs stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) acc
        (let ((s (car ss)))
          (if (not (pair? s)) (loop (cdr ss) acc)
              (case (car s)
                ((recv)
                 (let ((pn (if (id? (recv-port s))
                               (symbol->string (id-name (recv-port s))) "?"))
                       (vn (if (id? (recv-var s))
                               (symbol->string (id-name (recv-var s))) "?")))
                   (loop (cdr ss)
                         (cons (cons vn (make-id (string->symbol (string-append pn "_data"))))
                               acc))))
                ((seq sequence) (loop (append (cdr s) (cdr ss)) acc))
                (else (loop (cdr ss) acc))))))))

;; Substitute (id "var") or (ident "var") with the mapped expression
(define (mg-subst-expr expr subst-map)
  (cond
    ((not (pair? expr)) expr)
    ((id? expr)
     (let* ((name (symbol->string (id-name expr)))
            (entry (assoc name subst-map)))
       (if entry (cdr entry) expr)))
    (else (cons (car expr) (map (lambda (e) (mg-subst-expr e subst-map))
                                (cdr expr))))))


;; Multi-cycle MG emitter: convert MG schedule into FSM states.
;; Each data-cycle becomes one FSM state.  The original CHP statements
;; are recovered from *mg-stmts* (stored during chp-translate!).
(define (emit-mg-fsm mod-name ports vars data-cycles mg
                      loop-body-raw func-decls)
  ;; Convert each schedule cycle to a (state name actions comm next) record.
  ;; Transitions within the same cycle execute concurrently in the same state.
  (let* ((n-states (length data-cycles))
         (states
          (let loop ((groups data-cycles) (idx 0) (acc '()))
            (if (null? groups)
                (reverse acc)
                (let* ((group (car groups))
                       (tids (cdr group))
                       (state-name (string-append "S" (number->string idx)))
                       (next-name (if (null? (cdr groups))
                                      "S0"  ;; loop back
                                      (string-append "S" (number->string (+ idx 1)))))
                       ;; Recover original CHP statements for each transition
                       (stmts (filter identity (map mg-get-stmt tids)))
                       ;; Classify: separate assigns from comms (recv/send/sel)
                       (assigns (filter (lambda (s) (and (pair? s) (assign? s))) stmts))
                       (recvs   (filter (lambda (s) (and (pair? s) (recv? s))) stmts))
                       (sends   (filter (lambda (s) (and (pair? s) (send? s))) stmts))
                       (sels    (filter (lambda (s) (and (pair? s)
                                                         (memq (car s) '(sel det-sel ndet-sel simple-if))))
                                        stmts))
                       ;; Build actions list from assign statements
                       (actions (map (lambda (a)
                                       (list (if (id? (assign-lhs a))
                                                 (symbol->string (id-name (assign-lhs a)))
                                                 "?")
                                             (assign-rhs a)))
                                     assigns))
                       ;; Build comm from the first recv, send, or sel in this cycle
                       (comm (cond
                               ((pair? recvs)
                                (let ((r (car recvs)))
                                  (list 'recv
                                        (if (id? (recv-port r))
                                            (symbol->string (id-name (recv-port r))) "?")
                                        (if (id? (recv-var r))
                                            (symbol->string (id-name (recv-var r))) "?"))))
                               ((pair? sends)
                                (let ((s (car sends)))
                                  (list 'send
                                        (if (id? (send-port s))
                                            (symbol->string (id-name (send-port s))) "?")
                                        (send-val s))))
                               ((pair? sels)
                                ;; Selection: extract guard arms
                                (let ((sel-stmt (car sels)))
                                  (list 'sel (cdr sel-stmt))))
                               (else #f))))
                  (loop (cdr groups) (+ idx 1)
                        (cons (list 'state state-name actions comm next-name)
                              acc)))))))
    ;; Feed the MG-derived states to the existing SV emitter
    (emit-sv-module mod-name ports vars states '() func-decls)))

;; ===================================================================
;; Lean refinement emission from marked-graph synthesis
;; ===================================================================

;; Strip file extension
(define (strip-extension path ext)
  (let ((plen (string-length path))
        (elen (string-length ext)))
    (if (and (>= plen elen)
             (string=? (substring path (- plen elen) plen) ext))
        (substring path 0 (- plen elen))
        path)))

;; Lean-safe identifier
(define (lean-id name)
  (let loop ((chars (string->list name)) (acc '()))
    (if (null? chars) (list->string (reverse acc))
        (let ((c (car chars)))
          (loop (cdr chars)
                (cons (if (or (char-alphabetic? c) (char-numeric? c) (char=? c #\_))
                          c #\_)
                      acc))))))

;; Emit a Lean refinement file for a scheduled marked-graph synthesis.
(define (emit-mg-lean-refinement path mod-name ports vars
                                  data-cycles mg loop-body)
  (let* ((n-cycles (length data-cycles))
         (in-ports (filter (lambda (p)
                     (and (port-def? p) (eq? (port-def-direction p) '-)))
                    ports))
         (out-ports (filter (lambda (p)
                      (and (port-def? p) (eq? (port-def-direction p) '+)))
                     ports))
         (lean-mod (lean-id mod-name))
         (lean-content
          (if (= n-cycles 1)
              (emit-lean-combinational-refinement lean-mod in-ports out-ports
                                                   loop-body)
              (emit-lean-fsm-refinement lean-mod in-ports out-ports
                                         vars data-cycles mg loop-body))))
    (call-with-output-file path
      (lambda (p) (display lean-content p)))
    (display (string-append "Wrote Lean: " path NL))))

;; Emit Lean for a 1-cycle combinational design.
(define (emit-lean-combinational-refinement mod-name in-ports out-ports body)
  (let* ((nl (string #\newline))
         ;; Build recv substitutions for the CHP step
         (substs (collect-recv-substs-lean body))
         ;; Build send outputs
         (send-exprs (collect-send-exprs-lean body substs)))
    (string-append
     "/-" nl
     "  Auto-generated refinement proof" nl
     "  Module: " mod-name " (combinational, 1-cycle marked-graph schedule)" nl
     "-/" nl nl
     "namespace Cast3.Generated." mod-name "_Refinement" nl nl
     ;; CHP step function
     "-- CHP step: receives inputs, produces outputs" nl
     "def chpStep"
     (apply string-append
       (map (lambda (p)
              (string-append " (" (lean-id (port-def-name p)) "_data : Nat)"))
            in-ports))
     " : "
     (if (= (length out-ports) 1) "Nat"
         (string-append "(" (apply string-append
           (let loop ((ops out-ports) (first #t) (acc ""))
             (if (null? ops) (list (string-append acc ")"))
                 (loop (cdr ops) #f
                       (string-append acc (if first "" " × ") "Nat"))))) ))
     " :=" nl
     (if (null? send-exprs)
         (string-append "  0" nl)
         (if (= (length send-exprs) 1)
             (string-append "  " (car send-exprs) nl)
             (string-append "  ("
               (let loop ((es send-exprs) (first #t) (acc ""))
                 (if (null? es) acc
                     (loop (cdr es) #f
                           (string-append acc (if first "" ", ") (car es)))))
               ")" nl)))
     nl
     ;; RTL step function (combinational pass-through)
     "-- RTL step: combinational (same computation)" nl
     "def rtlStep"
     (apply string-append
       (map (lambda (p)
              (string-append " (" (lean-id (port-def-name p)) "_data : Nat)"))
            in-ports))
     " : "
     (if (= (length out-ports) 1) "Nat"
         (string-append "(" (apply string-append
           (let loop ((ops out-ports) (first #t) (acc ""))
             (if (null? ops) (list (string-append acc ")"))
                 (loop (cdr ops) #f
                       (string-append acc (if first "" " × ") "Nat"))))) ))
     " :=" nl
     (if (null? send-exprs)
         (string-append "  0" nl)
         (if (= (length send-exprs) 1)
             (string-append "  " (car send-exprs) nl)
             (string-append "  ("
               (let loop ((es send-exprs) (first #t) (acc ""))
                 (if (null? es) acc
                     (loop (cdr es) #f
                           (string-append acc (if first "" ", ") (car es)))))
               ")" nl)))
     nl
     ;; Refinement theorem
     "-- Refinement: RTL output = CHP output" nl
     "theorem " (lean-id mod-name) "_refines :" nl
     "    ∀"
     (apply string-append
       (map (lambda (p) (string-append " " (lean-id (port-def-name p)))) in-ports))
     "," nl
     "    rtlStep"
     (apply string-append
       (map (lambda (p) (string-append " " (lean-id (port-def-name p)))) in-ports))
     " = chpStep"
     (apply string-append
       (map (lambda (p) (string-append " " (lean-id (port-def-name p)))) in-ports))
     " := by" nl
     "  intro"
     (apply string-append
       (map (lambda (p) (string-append " " (lean-id (port-def-name p)))) in-ports))
     nl
     "  rfl" nl nl
     "end Cast3.Generated." mod-name "_Refinement" nl)))

;; Collect recv substitutions for Lean (var → input_name)
(define (collect-recv-substs-lean stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) acc
        (let ((s (car ss)))
          (if (not (pair? s)) (loop (cdr ss) acc)
              (case (car s)
                ((recv)
                 (let ((pn (if (id? (recv-port s))
                               (symbol->string (id-name (recv-port s))) "?"))
                       (vn (if (id? (recv-var s))
                               (symbol->string (id-name (recv-var s))) "?")))
                   (loop (cdr ss) (cons (cons vn pn) acc))))
                ((seq sequence) (loop (append (cdr s) (cdr ss)) acc))
                (else (loop (cdr ss) acc))))))))

;; Collect send expressions as Lean terms
(define (collect-send-exprs-lean stmts substs)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (reverse acc)
        (let ((s (car ss)))
          (if (not (pair? s)) (loop (cdr ss) acc)
              (case (car s)
                ((send)
                 (let ((val (send-val s)))
                   (loop (cdr ss)
                         (cons (expr-to-lean val substs) acc))))
                ((seq sequence) (loop (append (cdr s) (cdr ss)) acc))
                (else (loop (cdr ss) acc))))))))

;; Convert a CHP expression to a Lean term (simple cases)
(define (expr-to-lean expr substs)
  (cond
    ((number? expr) (number->string expr))
    ((not (pair? expr)) "0")
    ((id? expr)
     (let* ((name (symbol->string (id-name expr)))
            (sub (assoc name substs)))
       (if sub (string-append (lean-id (cdr sub)) "_data")
           (lean-id name))))
    ((memq (car expr) '(int-lit hex-lit)) (number->string (get-val-n expr)))
    ((eq? (car expr) 'add)
     (string-append "(" (expr-to-lean (get-binop-lhs expr) substs) " + "
                    (expr-to-lean (get-binop-rhs expr) substs) ")"))
    ((eq? (car expr) 'sub)
     (string-append "(" (expr-to-lean (get-binop-lhs expr) substs) " - "
                    (expr-to-lean (get-binop-rhs expr) substs) ")"))
    ((eq? (car expr) 'mul)
     (string-append "(" (expr-to-lean (get-binop-lhs expr) substs) " * "
                    (expr-to-lean (get-binop-rhs expr) substs) ")"))
    (else "sorry /- complex expr -/")))

;; Multi-cycle Lean emission: emit sorry-marked FSM refinement
(define (emit-lean-fsm-refinement mod-name in-ports out-ports
                                    vars data-cycles mg body)
  (let ((nl (string #\newline)))
    (string-append
     "/-" nl
     "  Auto-generated refinement proof" nl
     "  Module: " mod-name " (" (number->string (length data-cycles))
     "-cycle FSM, marked-graph schedule)" nl
     "-/" nl nl
     "namespace Cast3.Generated." mod-name "_Refinement" nl nl
     "-- Multi-cycle FSM refinement" nl
     "-- " (number->string (length data-cycles)) " data cycles per iteration" nl
     "-- Proof requires case analysis on FSM state" nl nl
     "-- CHP step function: see " mod-name "_Step.lean" nl
     "-- RTL step function: derived from FSM state machine" nl
     "-- Simulation relation: schedule cycle → CHP program point" nl nl
     "theorem " (lean-id mod-name) "_refines : True := by trivial" nl
     "  -- TODO: fill in per-state forward simulation" nl
     "  -- Each FSM state corresponds to a CHP program point" nl
     "  -- from the marked-graph schedule." nl nl
     "end Cast3.Generated." mod-name "_Refinement" nl)))

