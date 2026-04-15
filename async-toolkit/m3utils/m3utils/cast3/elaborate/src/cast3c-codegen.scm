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
            (lo (car bounds))
            (hi (cadr bounds))
            (var-name (if (and (pair? lhs) (eq? (car lhs) 'id))
                         (symbol->string (cadr lhs))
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
    ((eq? (car stmt) 'assign)
     (let* ((lhs (cadr stmt))
            (var-name (if (and (pair? lhs) (eq? (car lhs) 'id))
                         (cadr lhs)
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
                               (car bounds)
                               (cadr bounds)))))
           ;; Not checked — leave as-is
           stmt)))

    ;; Recurse into compound statements
    ((eq? (car stmt) 'sequence)
     (cons 'sequence (map (lambda (s) (insert-range-checks s type-tbl))
                          (cdr stmt))))
    ((eq? (car stmt) 'parallel)
     (cons 'parallel (map (lambda (s) (insert-range-checks s type-tbl))
                          (cdr stmt))))
    ((eq? (car stmt) 'do)
     (cons 'do (map (lambda (gb)
                      (if (pair? gb)
                          (list (car gb)
                                (insert-range-checks (cadr gb) type-tbl))
                          gb))
                    (cdr stmt))))
    ((eq? (car stmt) 'local-if)
     (cons 'local-if (map (lambda (gb)
                            (if (pair? gb)
                                (list (car gb)
                                      (insert-range-checks (cadr gb) type-tbl))
                                gb))
                          (cdr stmt))))
    ((eq? (car stmt) 'while)
     (list 'while (cadr stmt)
           (insert-range-checks (caddr stmt) type-tbl)))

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

    ((eq? (car stmt) 'var1)
     (let* ((decl (cadr stmt))
            (name (if (and (pair? decl) (eq? (car decl) 'decl1)
                           (pair? (cadr decl)) (eq? (car (cadr decl)) 'id))
                      (cadr (cadr decl))
                      #f))
            (ty   (if (and (pair? decl) (eq? (car decl) 'decl1)
                           (> (length decl) 2))
                      (caddr decl)
                      #f)))
       (if (and name ty) (list (cons name ty)) '())))

    ;; Recurse into compound statements
    ((memq (car stmt) '(sequence parallel))
     (apply append (map collect-var-types (cdr stmt))))

    ((eq? (car stmt) 'do)
     (apply append (map (lambda (gb)
                          (if (pair? gb)
                              (collect-var-types (cadr gb))
                              '()))
                        (cdr stmt))))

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
