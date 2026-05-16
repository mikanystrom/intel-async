;; cast3c-codegen.scm — CHP-3 code generation extensions for cspc
;;
;; Extends cspc's codegen-m3.scm with CHP-3-specific code generation:
;;
;; 1. Range-check insertion for checked types (nat[lo..hi], int[lo..hi])
;; 2. Procedure compilation (Phase B2 — future)
;; 3. Record field access codegen (Phase D — future)
;;
;; The key extension: for checked types, emit a runtime range check
;; after arithmetic instead of a silent mask.
;;
;; Depends on: cast3c-types.scm (checked-type?, get-check-bounds)
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; 0. S-expression node accessors
;; ===================================================================
;;
;; Accessors for structured AST nodes processed in this file.
;; These replace bare car/cdr on known node types, per
;; coding-practices.tex.

;; Generic tag accessor for any tagged S-expression node.
;; (sexp-tag '(assign lhs rhs)) = (car '(assign lhs rhs)) = 'assign
(define (sexp-tag node) (car node))

;; Bounds pair from get-check-bounds: (lo hi)
;; (get-bounds-lo b) = (car b) for (LO hi)
(define (get-bounds-lo b) (car b))
;; (get-bounds-hi b) = (cadr b) for (lo HI)
(define (get-bounds-hi b) (cadr b))

;; id node: (id sym)
;; (get-id-name node) = (cadr node) for (id SYM)
(define (get-id-name node) (cadr node))

;; assign node: (assign lhs rhs)
;; (get-assign-lhs s) = (cadr s) for (assign LHS rhs)
(define (get-assign-lhs s) (cadr s))

;; Compound statement children: (sequence s1 s2 ...), (parallel s1 s2 ...)
;; (get-compound-stmts s) = (cdr s) for (sequence S1 S2 ...)
(define (get-compound-stmts s) (cdr s))

;; Guarded-command pairs: (do gb1 gb2 ...), (local-if gb1 gb2 ...)
;; (get-guarded-pairs s) = (cdr s) for (do GB1 GB2 ...)
(define (get-guarded-pairs s) (cdr s))

;; Guard-body pair within do/local-if: (guard body)
;; (get-gc-guard gb) = (car gb) for (GUARD body)
(define (get-gc-guard gb) (car gb))
;; (get-gc-body gb) = (cadr gb) for (guard BODY)
(define (get-gc-body gb) (cadr gb))

;; while node: (while guard body)
;; (get-while-guard s) = (cadr s) for (while GUARD body)
(define (get-while-guard s) (cadr s))
;; (get-while-body s) = (caddr s) for (while guard BODY)
(define (get-while-body s) (caddr s))

;; var1 node: (var1 decl ...)
;; (get-var1-decl s) = (cadr s) for (var1 DECL ...)
(define (get-var1-decl s) (cadr s))

;; decl1 node: (decl1 id-node type init)
;; (get-decl1-id-node d) = (cadr d) for (decl1 ID-NODE type init)
(define (get-decl1-id-node d) (cadr d))
;; (get-decl1-type-expr d) = (caddr d) for (decl1 id-node TYPE init)
(define (get-decl1-type-expr d) (caddr d))

;; ===================================================================
;; 1. Range-check M3 code emission
;; ===================================================================

;; Generate an M3 range-check statement for a checked assignment.
;;
;; For an assignment to a checked variable x : nat[lo..hi]:
;;
;;   frame.x := <rhs>;
;;   IF frame.x < lo OR frame.x > hi THEN
;;     CspIntrinsics.RangeError("x", frame.x, lo, hi)
;;   END;
;;
;; This replaces cspc's m3-mask-native-assign for checked types.
;; For unchecked types (bits[W], sbits[W]), the original mask is used.

(define (m3-range-check-assign var-name lhs-m3 rhs-m3 lo hi)
  ;; Emit the assignment followed by a range check.
  ;; lhs-m3: compiled M3 lvalue (e.g., "frame.x")
  ;; rhs-m3: compiled M3 rhs expression
  ;; lo, hi: bounds as Scheme numbers
  (string-append
   lhs-m3 " := " rhs-m3 ";\n"
   "IF " lhs-m3 " < " (number->string lo)
   " OR " lhs-m3 " > " (number->string hi) " THEN\n"
   "  CspIntrinsics.RangeError(\"" var-name "\", "
   lhs-m3 ", " (number->string lo) ", " (number->string hi) ")\n"
   "END"))

;; Decide whether to emit a range check or a mask for an assignment.
;;
;; This is the replacement for the inner logic of
;; m3-compile-native-int-assign that chooses between:
;;   - No wrapping (range fits)
;;   - m3-mask-native-assign (unchecked, wrapping)
;;   - m3-range-check-assign (checked, error on overflow)

(define (m3-wrap-assignment pc lhs lhs-m3 rhs-m3 tgt-type in-range)
  (cond
    ;; Range already fits → no wrapping needed
    (in-range
     (string-append lhs-m3 " := " rhs-m3))

    ;; Checked type → range check
    ((checked-type? tgt-type)
     (let* ((bounds (get-check-bounds tgt-type))
            (lo (get-bounds-lo bounds))
            (hi (get-bounds-hi bounds))
            (var-name (if (and (pair? lhs) (eq? (sexp-tag lhs) 'id))
                         (symbol->string (get-id-name lhs))
                         "?")))
       (m3-range-check-assign var-name lhs-m3 rhs-m3 lo hi)))

    ;; Unchecked type → mask (existing cspc behavior)
    (else
     (string-append lhs-m3 " := "
                    (m3-mask-native-assign tgt-type rhs-m3)))))


;; ===================================================================
;; 2. CspIntrinsics.RangeError — runtime support
;; ===================================================================

;; The range error procedure needs to be available in cspsimlib.
;; For now, we define it as a simple abort with a message.
;; This would be added to CspIntrinsics.m3:
;;
;;   PROCEDURE RangeError(name: TEXT; val, lo, hi: Word.T) =
;;     BEGIN
;;       IO.Put("Range error: " & name & " = " & Fmt.Int(val)
;;              & " not in [" & Fmt.Int(lo) & ".." & Fmt.Int(hi) & "]\n");
;;       Process.Abort()
;;     END RangeError;
;;
;; For the compiler, we emit calls to this procedure.


;; ===================================================================
;; 3. Integration hook for m3-compile-native-int-assign
;; ===================================================================

;; To integrate with cspc's codegen, replace the builder lambda in
;; m3-compile-native-int-assign.  The original:
;;
;;   (builder
;;    (lambda(rhs)
;;      (if in-range
;;          (sa comp-lhs rhs)
;;          (sa comp-lhs (m3-mask-native-assign tgt-type rhs)))))
;;
;; Becomes:
;;
;;   (builder
;;    (lambda(rhs)
;;      (m3-wrap-assignment pc lhs comp-lhs rhs tgt-type in-range)))
;;
;; This is a single-line change in codegen-m3.scm, replacing the
;; if/mask logic with our checked/unchecked-aware wrapper.


;; ===================================================================
;; 4. Pass-level range-check insertion (alternative approach)
;; ===================================================================

;; An alternative to modifying codegen-m3.scm is to insert range
;; checks as additional statements BEFORE code generation.  This
;; works as a post-processing pass after compile9!.
;;
;; For each (assign lhs rhs) where lhs has a checked type:
;;   Replace with:
;;     (sequence
;;       (assign lhs rhs)
;;       (eval (apply (id _range_check) lhs lo hi)))
;;
;; The _range_check intrinsic would be compiled to the IF/THEN/END
;; pattern.  This approach avoids modifying codegen-m3.scm.

(define (insert-range-checks stmt type-tbl)
  ;; Walk the statement tree and insert range checks after assignments
  ;; to checked variables.
  ;; type-tbl: hash table mapping variable names to their types
  (cond
    ((not (pair? stmt)) stmt)

    ;; Assignment: check if LHS is a checked type
    ((eq? (sexp-tag stmt) 'assign)
     (let* ((lhs (get-assign-lhs stmt))
            (var-name (if (and (pair? lhs) (eq? (sexp-tag lhs) 'id))
                         (get-id-name lhs)
                         #f))
            (ty (if var-name
                    (type-tbl-lookup type-tbl var-name)
                    #f)))
       (if (and ty (checked-type? ty))
           (let ((bounds (get-check-bounds ty)))
             ;; Wrap in sequence: assign + range check
             (list 'sequence
                   stmt
                   (list 'eval
                         (list 'apply (list 'id '_range_check)
                               lhs
                               (get-bounds-lo bounds)
                               (get-bounds-hi bounds)))))
           ;; Not checked — leave as-is
           stmt)))

    ;; Recurse into compound statements
    ((eq? (sexp-tag stmt) 'sequence)
     (cons 'sequence (map (lambda (s) (insert-range-checks s type-tbl))
                          (get-compound-stmts stmt))))
    ((eq? (sexp-tag stmt) 'parallel)
     (cons 'parallel (map (lambda (s) (insert-range-checks s type-tbl))
                          (get-compound-stmts stmt))))
    ((eq? (sexp-tag stmt) 'do)
     (cons 'do (map (lambda (gb)
                      (if (pair? gb)
                          (list (get-gc-guard gb)
                                (insert-range-checks (get-gc-body gb) type-tbl))
                          gb))
                    (get-guarded-pairs stmt))))
    ((eq? (sexp-tag stmt) 'local-if)
     (cons 'local-if (map (lambda (gb)
                            (if (pair? gb)
                                (list (get-gc-guard gb)
                                      (insert-range-checks (get-gc-body gb) type-tbl))
                                gb))
                          (get-guarded-pairs stmt))))
    ((eq? (sexp-tag stmt) 'while)
     (list 'while (get-while-guard stmt)
           (insert-range-checks (get-while-body stmt) type-tbl)))

    ;; All other statements: pass through
    (else stmt)))

;; Helper: look up a type in a type table (alist or hash table)
(define (type-tbl-lookup tbl var-name)
  (cond
    ((pair? tbl) (let ((entry (assq var-name tbl)))
                   (if entry (cdr entry) #f)))
    (else #f)))


;; ===================================================================
;; 5. Build type table from var1 declarations
;; ===================================================================

;; Walk the statement tree and collect (name . type) pairs from var1
;; declarations.  Returns an alist.

(define (collect-var-types stmt)
  (cond
    ((not (pair? stmt)) '())

    ((eq? (sexp-tag stmt) 'var1)
     (let* ((decl (get-var1-decl stmt))
            (name (if (and (pair? decl) (eq? (sexp-tag decl) 'decl1)
                           (pair? (get-decl1-id-node decl))
                           (eq? (sexp-tag (get-decl1-id-node decl)) 'id))
                      (get-id-name (get-decl1-id-node decl))
                      #f))
            (ty   (if (and (pair? decl) (eq? (sexp-tag decl) 'decl1)
                           (> (length decl) 2))
                      (get-decl1-type-expr decl)
                      #f)))
       (if (and name ty) (list (cons name ty)) '())))

    ;; Recurse into compound statements
    ((memq (sexp-tag stmt) '(sequence parallel))
     (apply append (map collect-var-types (get-compound-stmts stmt))))

    ((eq? (sexp-tag stmt) 'do)
     (apply append (map (lambda (gb)
                          (if (pair? gb)
                              (collect-var-types (get-gc-body gb))
                              '()))
                        (get-guarded-pairs stmt))))

    (else '())))


;; ===================================================================
;; 6. Top-level: apply range checks to a compiled program
;; ===================================================================

;; Call this after the adapter produces the cspc body but before
;; feeding to compile!.  It inserts range checks for all checked
;; variable assignments.

(define (apply-range-checks! text)
  (let ((type-tbl (collect-var-types text)))
    (insert-range-checks text type-tbl)))


(display "cast3c-codegen.scm loaded.")
(newline)
