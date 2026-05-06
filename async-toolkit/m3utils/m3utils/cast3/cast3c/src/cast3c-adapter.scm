;; cast3c-adapter.scm — S-expression adapter: CHP-3 flat-design → cspc format
;;
;; Converts the elaborated flat-design S-expression from the CAST-3
;; parser/elaborator into the internal format that cspc's 9-pass
;; compilation pipeline expects.
;;
;; Usage:
;;   (load "cast3c-adapter.scm")
;;   (define cspc-body (chp3-to-cspc chp-sexp))
;;   ;; cspc-body is now in cspc's (sequence ...) format
;;
;; The adapter handles LOWERING logic only:
;;   - Enum/constant resolution (member-access → integer)
;;   - Type intrinsics (bitsize, first, last, succ, pred, val, ord)
;;   - Set expansion (set-member → bitmask tests)
;;   - Pack/unpack intrinsics
;;   - Reduction expressions
;;   - Statement lowering (ghost stripping, post-inc/dec, block scoping)
;;   - Type conversion (old formats, named-type resolution, enum widths)
;;   - Variable declaration conversion (var-decl→var1 with decl1)
;;
;; Pass-through nodes (operators, array-access, probe, etc.) are handled
;; by a generic recursive default case.
;;
;; IMPORTANT: All conversion functions are prefixed cast3c- to avoid
;; name collisions with cspc's own convert-stmt, convert-expr,
;; convert-type, and convert-port, which are loaded later by cast3c.scm.
;;
;; April 15, 2026 — Agent D

;; ===================================================================
;; -1. Polyfills for standalone mscheme (not needed inside cast3c M3 binary)
;; ===================================================================

;; filter: not built into standalone mscheme but provided by SchemeStubs
;; in the M3-compiled cast3c binary.  Safe to redefine unconditionally.
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

;; ===================================================================
;; 0. Bit-width helper (fallback if not loaded from cast3c-driver.scm)
;; ===================================================================

;; Evaluate a compile-time arithmetic expression to a number.
;; Handles both old format (add a b), (int-lit N) and new format
;; (+ a b), bare numbers.
;; Returns #f if expression contains unresolvable symbols.
(define (cast3c-eval-width-expr expr)
  (cond
   ((number? expr) expr)
   ((not (pair? expr)) #f)
   ;; Old format (int-lit N) / (hex-lit N) — kept for backward compat
   ((eq? (car expr) 'int-lit) (cadr expr))
   ((eq? (car expr) 'hex-lit) (cadr expr))
   ;; New format: symbolic operators
   ((memq (car expr) '(+ add))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (+ a b) #f)))
   ((memq (car expr) '(- sub))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (- a b) #f)))
   ((memq (car expr) '(* mul))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (* a b) #f)))
   ((memq (car expr) '(<< lshift))
    (let ((a (cast3c-eval-width-expr (cadr expr)))
          (b (cast3c-eval-width-expr (caddr expr))))
      (if (and a b) (arithmetic-shift a b) #f)))
   (else #f)))

;; cast3c-type-bit-width is defined in cast3c-driver.scm (loaded after
;; this file).  It handles all type formats including named types,
;; enums, records, and arrays.  The adapter's copy was removed in
;; Phase 6 of the adapter elimination (no longer needed since the
;; driver's version is always available).
;;
;; REMOVED: old cast3c-type-bit-width definition (Phase 6).

;; ===================================================================
;; Helpers for rep/abstract/decode encoding conversion
;; ===================================================================

(define (cast3c-resolve-type-name ty-expr)
  (cond
    ((string? ty-expr) ty-expr)
    ((symbol? ty-expr) (symbol->string ty-expr))
    ((not (pair? ty-expr)) #f)
    ((memq (car ty-expr) '(ident named-type))
     (cadr ty-expr))
    ((eq? (car ty-expr) 'id)
     (let ((n (cadr ty-expr)))
       (if (symbol? n) (symbol->string n) n)))
    ((eq? (car ty-expr) 'field-access)
     (let ((field (caddr ty-expr)))
       (if (string? field) field
           (if (symbol? field) (symbol->string field) #f))))
    (else #f)))

;; Variable → represents-type name map.
;; Populated during var-decl conversion so that abstract(x) with one
;; argument can find the encoding type of variable x.
(define *cast3c-var-repr-types* '())

(define (cast3c-register-var-repr-type! var-name type-name-expr)
  ;; If type-name-expr is a represents-type or resolves to a registered
  ;; non-ordinal enum, record the variable → type-name mapping.
  (define (find-repr-enum inner-enum)
    ;; Given an inline (enum-type v1 v2 ...), find the registered
    ;; non-ordinal enum whose value names match.
    (let ((names (if (and (pair? inner-enum) (eq? (car inner-enum) 'enum-type))
                     (map (lambda (v) (if (symbol? v) (symbol->string v) v))
                          (cdr inner-enum))
                     '())))
      (let loop ((types *cast3c-enum-types*))
        (cond ((null? types) #f)
              ((and (not (cast3c-enum-is-ordinal? (caar types)))
                    (equal? (map car (cdar types)) names))
               (caar types))
              (else (loop (cdr types)))))))
  (let ((tname (cond
                ;; Direct named type reference: (id state_oh)
                ((let ((n (cast3c-resolve-type-name type-name-expr)))
                   (and n (assoc n *cast3c-enum-types*)
                        (not (cast3c-enum-is-ordinal? n))
                        n)) => (lambda (n) n))
                ;; Inline represents-type
                ((and (pair? type-name-expr)
                      (eq? (car type-name-expr) 'represents-type))
                 (find-repr-enum (cadr type-name-expr)))
                (else #f))))
    (if tname
        (set! *cast3c-var-repr-types*
              (cons (cons var-name tname) *cast3c-var-repr-types*)))))

(define (cast3c-lookup-var-repr-type var-expr)
  ;; Given an expression like (id e), return the represents type name
  ;; if the variable was declared with a represents type.
  (if (and (pair? var-expr) (eq? (car var-expr) 'id))
      (let* ((sym (cadr var-expr))
             (name (if (symbol? sym) (symbol->string sym) sym)))
        (let ((entry (assoc name *cast3c-var-repr-types*)))
          (if entry (cdr entry) #f)))
      #f))

(define (cast3c-emit-encoding-chain val-expr table)
  (cons 'if
    (append
      (map (lambda (entry)
             (list (list '== val-expr (car entry))
                   (cdr entry)))
           table)
      (list (list 'else val-expr)))))

(define (cast3c-emit-decoding-chain val-expr table)
  (cons 'if
    (append
      (map (lambda (entry)
             (list (list '== val-expr (cdr entry))
                   (car entry)))
           table)
      (list (list 'else 0)))))

;; ===================================================================
;; 1. Expression conversion: CHP-3 expressions → cspc expressions
;; ===================================================================

(define (cast3c-convert-expr expr)
  (cond
    ;; Atoms: bare numbers, booleans, strings pass through
    ((number? expr) expr)
    ((boolean? expr) (if expr 1 0))
    ((string? expr) expr)
    ((not (pair? expr)) expr)
    ((null? expr) expr)

    ;; -----------------------------------------------------------------
    ;; Enum/constant resolution via member-access
    ;; -----------------------------------------------------------------

    ;; (member-access (id T) val) — resolve enum values and constants
    ((eq? (car expr) 'member-access)
     (let* ((base-raw (cadr expr))
            (field-sym (caddr expr))
            (field-str (if (symbol? field-sym) (symbol->string field-sym) field-sym))
            (base-name (if (and (pair? base-raw) (eq? (car base-raw) 'id))
                           (let ((n (cadr base-raw)))
                             (if (symbol? n) (symbol->string n) n))
                           #f))
            (enum-val (if base-name
                          (cast3c-enum-lookup base-name field-str)
                          #f)))
       (if enum-val
           enum-val
           (let* ((iface-entry (if base-name
                                   (assoc base-name *cast3c-iface-constants*)
                                   #f))
                  (const-val (or (if iface-entry
                                    (let ((cv (assoc field-str (cdr iface-entry))))
                                      (if cv (cdr cv) #f))
                                    #f)
                                 (let ((cv (assoc field-str *cast3c-constants*)))
                                   (if cv (cdr cv) #f)))))
             (if const-val
                 (if (number? const-val) const-val
                     (cast3c-convert-expr const-val))
                 (list 'member-access (cast3c-convert-expr base-raw) field-sym))))))

    ;; -----------------------------------------------------------------
    ;; Old format: (call ...) with builtin handling
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'call)
     (let* ((callee (cadr expr))
            (name (cond ((string? callee) callee)
                        ((and (pair? callee) (eq? (car callee) 'ident))
                         (cadr callee))
                        ((and (pair? callee) (eq? (car callee) 'id))
                         (let ((n (cadr callee)))
                           (if (symbol? n) (symbol->string n) n)))
                        (else #f))))
       (cond
         ((and name (string=? name "b2i"))
          (cast3c-convert-expr (caddr expr)))
         ((and name (string=? name "i2b"))
          (list '!= (cast3c-convert-expr (caddr expr)) 0))
         ((and name (string=? name "ord"))
          (cast3c-convert-expr (caddr expr)))
         ((and name (string=? name "val"))
          (cast3c-convert-expr (caddr expr)))
         ((and name (string=? name "succ"))
          (list '+ (cast3c-convert-expr (caddr expr)) 1))
         ((and name (string=? name "pred"))
          (list '- (cast3c-convert-expr (caddr expr)) 1))
         (else
          (cons 'apply
                (cons (cond
                        ((string? callee) (list 'id (string->symbol callee)))
                        ((and (pair? callee) (eq? (car callee) 'ident))
                         (list 'id (string->symbol (cadr callee))))
                        ((and (pair? callee) (eq? (car callee) 'id))
                         callee)
                        (else (cast3c-convert-expr callee)))
                      (map cast3c-convert-expr (cddr expr))))))))

    ;; -----------------------------------------------------------------
    ;; Pack/unpack intrinsics
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'pack)
     (list 'call-intrinsic 'pack (cast3c-convert-expr (cadr expr))))
    ((eq? (car expr) 'unpack)
     (list 'call-intrinsic 'unpack (cast3c-convert-expr (cadr expr))))

    ;; -----------------------------------------------------------------
    ;; Reduction expressions
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'reduce-add)
     (list 'loop-expression
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           '+
           (cast3c-convert-expr (cadddr expr))))
    ((eq? (car expr) 'reduce-and)
     (list 'loop-expression
           (cast3c-convert-expr (cadr expr))
           (cast3c-convert-expr (caddr expr))
           '&
           (cast3c-convert-expr (cadddr expr))))

    ;; -----------------------------------------------------------------
    ;; Type intrinsics (CHP-3 manual, Type Operations)
    ;; cspc does not know these; reduce to integer literals here.
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'bitsize)
     (cast3c-type-bit-width (cadr expr)))

    ((eq? (car expr) 'bytesize)
     (let ((bits (cast3c-type-bit-width (cadr expr))))
       (if (number? bits) (quotient (+ bits 7) 8) bits)))

    ((eq? (car expr) 'first)
     (cast3c-type-first (cadr expr)))

    ((eq? (car expr) 'last)
     (cast3c-type-last (cadr expr)))

    ;; number(T): count of values in enum type T.
    ;; Compile-time constant.
    ((eq? (car expr) 'number)
     (let ((type-name (cast3c-resolve-type-name (cadr expr))))
       (if type-name
           (let ((count (cast3c-enum-count type-name)))
             (if (> count 0) count
                 ;; Not an enum — try bitsize-based count
                 (cast3c-convert-expr (cadr expr))))
           (cast3c-convert-expr (cadr expr)))))

    ;; succ(x): if x has an enum type annotation (3rd arg), check bounds.
    ;; succ(last(T)) is an error — emit assert(false) to abort.
    ((eq? (car expr) 'succ)
     (let ((v (cast3c-convert-expr (cadr expr)))
           (type-name (if (> (length expr) 2)
                          (cast3c-resolve-type-name (caddr expr))
                          #f)))
       (if (number? v)
           (+ v 1)
           (if (and type-name (> (cast3c-enum-count type-name) 0))
               (let ((last-val (- (cast3c-enum-count type-name) 1)))
                 (list 'if
                   (list (list '== v last-val)
                         (list 'eval (list 'call-intrinsic 'assert #f)))
                   (list 'else (list '+ v 1))))
               (list '+ v 1)))))

    ;; pred(x): if x has an enum type annotation (3rd arg), check bounds.
    ;; pred(first(T)) is an error — emit assert(false) to abort.
    ((eq? (car expr) 'pred)
     (let ((v (cast3c-convert-expr (cadr expr)))
           (type-name (if (> (length expr) 2)
                          (cast3c-resolve-type-name (caddr expr))
                          #f)))
       (if (number? v)
           (- v 1)
           (if (and type-name (> (cast3c-enum-count type-name) 0))
               (list 'if
                 (list (list '== v 0)
                       (list 'eval (list 'call-intrinsic 'assert #f)))
                 (list 'else (list '- v 1)))
               (list '- v 1)))))

    ((eq? (car expr) 'val)
     (cast3c-eval-val (cast3c-convert-expr (cadr expr)) (caddr expr)))

    ((eq? (car expr) 'ord)
     (cast3c-convert-expr (cadr expr)))

    ;; -----------------------------------------------------------------
    ;; Boolean/integer conversion intrinsics
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'b2i)
     (cast3c-convert-expr (cadr expr)))

    ((eq? (car expr) 'i2b)
     (list '!= (cast3c-convert-expr (cadr expr)) 0))

    ;; -----------------------------------------------------------------
    ;; rep/abstract/decode: enum encoding conversion
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'rep)
     (let* ((val-expr (cast3c-convert-expr (cadr expr)))
            (type-name (cast3c-resolve-type-name (caddr expr))))
       (if (or (not type-name) (cast3c-enum-is-ordinal? type-name))
           val-expr
           (let ((table (cast3c-enum-encoding-table type-name)))
             (if (number? val-expr)
                 (let ((enc (assoc val-expr table)))
                   (if enc (cdr enc) val-expr))
                 (cast3c-emit-encoding-chain val-expr table))))))

    ((eq? (car expr) 'abstract)
     (let ((val-expr (cast3c-convert-expr (cadr expr))))
       (let ((type-name
              (if (> (length expr) 2)
                  (cast3c-resolve-type-name (caddr expr))
                  ;; One-arg abstract: infer type from variable
                  (cast3c-lookup-var-repr-type (cadr expr)))))
         (if (or (not type-name) (cast3c-enum-is-ordinal? type-name))
             val-expr
             (let ((table (cast3c-enum-encoding-table type-name)))
               (if (number? val-expr)
                   ;; Constant: resolve at compile time
                   (let ((ord (cast3c-enum-encoding-to-ordinal type-name val-expr)))
                     (if ord ord val-expr))
                   ;; Non-constant: return value unchanged in expression context.
                   ;; Decoding is handled at statement level (assign handler).
                   val-expr))))))

    ((eq? (car expr) 'decode)
     (let* ((val-expr (cast3c-convert-expr (cadr expr)))
            (type-name (cast3c-resolve-type-name (caddr expr))))
       (if (or (not type-name) (cast3c-enum-is-ordinal? type-name))
           val-expr
           (let ((table (cast3c-enum-encoding-table type-name)))
             (if (number? val-expr)
                 ;; Constant: resolve at compile time (abort if invalid)
                 (let ((ord (cast3c-enum-encoding-to-ordinal type-name val-expr)))
                   (if ord ord
                       ;; Invalid encoding value: mark for runtime abort
                       (list 'call-intrinsic 'assert #f
                             (string-append "decode: invalid encoding "
                                            (number->string val-expr)))))
                 ;; Non-constant: return value unchanged in expression context.
                 ;; Decoding is handled at statement level (assign handler).
                 val-expr)))))

    ((eq? (car expr) 'some)
     (cast3c-convert-expr (cadr expr)))

    ;; Nondet/none → 0 (simulation default)
    ((memq (car expr) '(nondet none)) 0)

    ;; -----------------------------------------------------------------
    ;; Set operations: lowered to bitwise integer operations.
    ;; Sets are bits[N] bitmasks — native Word operations.
    ;; -----------------------------------------------------------------

    ;; set-union (+): bitwise OR
    ((eq? (car expr) 'set-union)
     (list '| (cast3c-convert-expr (cadr expr))
              (cast3c-convert-expr (caddr expr))))

    ;; set-intersect (*): bitwise AND
    ((eq? (car expr) 'set-intersect)
     (list '& (cast3c-convert-expr (cadr expr))
              (cast3c-convert-expr (caddr expr))))

    ;; set-diff (-): AND-NOT → a & (~b)
    ((eq? (car expr) 'set-diff)
     (list '& (cast3c-convert-expr (cadr expr))
              (list '~ (cast3c-convert-expr (caddr expr)))))

    ;; set-eq (=): integer equality (bitmasks compared directly)
    ((eq? (car expr) 'set-eq)
     (list '== (cast3c-convert-expr (cadr expr))
               (cast3c-convert-expr (caddr expr))))

    ;; set-ne (#): integer inequality
    ((eq? (car expr) 'set-ne)
     (list '!= (cast3c-convert-expr (cadr expr))
               (cast3c-convert-expr (caddr expr))))

    ;; set-subset (<=): (a & ~b) = 0
    ((eq? (car expr) 'set-subset)
     (list '== (list '& (cast3c-convert-expr (cadr expr))
                        (list '~ (cast3c-convert-expr (caddr expr))))
               0))

    ;; -----------------------------------------------------------------
    ;; Set-literal: (set-literal (set-type base) member1 member2 ...)
    ;; Each member resolves to an ordinal; emit bitmask 2^ord1 + 2^ord2 + ...
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'set-literal)
     (let* ((members (cddr expr))
            (ordinals
             (map (lambda (m)
                    (cond
                      ((number? m) m)
                      ((string? m)
                       ;; Look up enum value by name (qualified or bare)
                       (let ((dot-pos (cast3c-string-index-of m #\.)))
                         (if dot-pos
                             (let* ((type-name (substring m 0 dot-pos))
                                    (val-name (substring m (+ dot-pos 1)
                                                         (string-length m))))
                               (or (cast3c-enum-lookup type-name val-name) 0))
                             ;; Bare name: search all enums
                             (let eloop ((enums *cast3c-enum-types*))
                               (cond
                                 ((null? enums) 0)
                                 ((assoc m (cdr (car enums)))
                                  => (lambda (entry) (cdr entry)))
                                 (else (eloop (cdr enums))))))))
                      ((and (pair? m) (memq (car m) '(int-lit)))
                       (cadr m))
                      (else (let ((v (cast3c-convert-expr m)))
                              (if (number? v) v 0)))))
                  members))
            (mask (apply + (map (lambda (ord) (expt 2 ord)) ordinals))))
       mask))

    ;; -----------------------------------------------------------------
    ;; Set-member expansion to bitmask tests
    ;; -----------------------------------------------------------------

    ((eq? (car expr) 'set-member)
     (let* ((test-expr (cast3c-convert-expr (cadr expr)))
            (set-expr (caddr expr))
            (resolved-set
             (if (and (pair? set-expr) (memq (car set-expr) '(ident id)))
                 (let ((name (let ((n (cadr set-expr)))
                               (if (symbol? n) (symbol->string n) n))))
                   (or (let ((c (assoc name *cast3c-constants*)))
                         (if (and c (pair? (cdr c))
                                  (eq? (car (cdr c)) 'set-literal))
                             (cdr c) #f))
                       (let ((td (assoc name *cast3c-type-defs-table*)))
                         (if (and td (pair? (cdr td))
                                  (eq? (car (cdr td)) 'set-literal))
                             (cdr td) #f))
                       set-expr))
                 set-expr))
            ;; Runtime set variable: emit bitwise membership test directly
            (runtime-var (and (pair? resolved-set)
                              (memq (car resolved-set) '(ident id))))
            (members (if (and (pair? resolved-set)
                              (eq? (car resolved-set) 'set-literal))
                         (cddr resolved-set)
                         (if runtime-var
                             '()  ;; handled below
                             (cdr resolved-set))))
            (eqs (map (lambda (m)
                        (let ((m-val
                               (cond
                                 ((string? m)
                                  (let ((dot-pos (cast3c-string-index-of m #\.)))
                                    (if dot-pos
                                        (let* ((type-name (substring m 0 dot-pos))
                                               (val-name (substring m (+ dot-pos 1)
                                                                    (string-length m)))
                                               (repr-name
                                                (let ((len (string-length type-name)))
                                                  (if (and (> len 5)
                                                           (string=? (substring type-name (- len 5) len) "_enum"))
                                                      (string-append (substring type-name 0 (- len 5)) "_repr")
                                                      #f)))
                                               (repr-val (and repr-name (cast3c-enum-lookup repr-name val-name)))
                                               (v (or repr-val (cast3c-enum-lookup type-name val-name))))
                                          (if v v (list 'id (string->symbol m))))
                                        (let eloop ((enums *cast3c-enum-types*))
                                          (cond
                                            ((null? enums) (list 'id (string->symbol m)))
                                            ((assoc m (cdr (car enums)))
                                             => (lambda (entry) (cdr entry)))
                                            (else (eloop (cdr enums))))))))
                                 (else (cast3c-convert-expr m)))))
                          (list '== test-expr m-val)))
                      members)))
       ;; Runtime set variable: emit (s >> test-expr) & 1
       ;; The set is a bitmask; bit N is set iff ordinal N is a member.
       (if runtime-var
           (list '!= (list '& (list '>> (cast3c-convert-expr resolved-set)
                                         test-expr) 1) 0)
       ;; Constant set: use equality checks or bitmask shift
       (let ((numeric-vals (map (lambda (eq)
                                  (if (and (pair? eq) (eq? (car eq) '==)
                                           (number? (caddr eq)))
                                      (caddr eq) #f))
                                eqs)))
         (if (and (not (null? numeric-vals))
                  (not (memq #f numeric-vals))
                  (let all-small ((vs numeric-vals))
                    (or (null? vs) (and (>= (car vs) 0) (< (car vs) 64)
                                        (all-small (cdr vs))))))
             (let ((mask (apply + (map (lambda (v) (expt 2 v)) numeric-vals))))
               (list '!= (list '& (list '>> mask test-expr) 1) 0))
             (cond ((null? eqs) 0)
                   ((null? (cdr eqs)) (car eqs))
                   (else (let fold ((rest (cdr eqs)) (acc (car eqs)))
                           (if (null? rest) acc
                               (fold (cdr rest) (list '| acc (car rest))))))))))))

    ;; -----------------------------------------------------------------
    ;; Default: recurse on all children (handles all pass-through nodes:
    ;; id, apply, bits, not, binary/unary ops, array-access, probe,
    ;; recv-expression, peek, if-expr, cond-expr, floored-div,
    ;; floored-mod, string-conv, call-qualified, call-lvalue,
    ;; array-constructor, record-constructor, etc.)
    ;; -----------------------------------------------------------------
    (else
     (if (pair? expr)
         (map cast3c-convert-expr expr)
         expr))))


;; ===================================================================
;; Type intrinsic helpers
;; ===================================================================
;;
;; These unwrap the raw CHP-3 type sexp (nat-sugar-type, bits-type,
;; nat-type, int-type, enum-type, named-type) to produce integer
;; literals for `first`, `last`, and `val`.  cast3c-type-bit-width
;; already exists in cast3c-driver.scm for `bitsize`.

;; First value of a type.  Returns an integer or falls back to the
;; original sexp when the type is not resolvable at compile time.
(define (cast3c-type-first ty)
  (cond
    ((not (pair? ty)) 0)
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty))
           (width (cadddr ty)))
       (if (and signed (number? width))
           (- (expt 2 (- width 1)))
           0)))
    ;; New format: (boolean #f) → 0
    ((eq? (car ty) 'boolean) 0)
    ;; Old format
    ((memq (car ty) '(nat-sugar-type bits-type bool-type)) 0)
    ((eq? (car ty) 'sbits-type)
     (let ((w (cast3c-type-width-of ty)))
       (if (number? w) (- (expt 2 (- w 1))) 0)))
    ((eq? (car ty) 'nat-type)
     (cast3c-lit-value (cadr ty) 0))
    ((eq? (car ty) 'int-type)
     (cast3c-lit-value (cadr ty) 0))
    ((eq? (car ty) 'enum-type)
     ;; Anonymous enum-type sexp: (enum-type "V1" "V2" ...).  Resolve
     ;; via the first value name if it's a registered enum constant.
     (let ((vals (cdr ty)))
       (if (null? vals) 0
           (let ((hit (cast3c-lookup-enum-constant (car vals))))
             (if hit (cdr hit) 0)))))
    ((eq? (car ty) 'represents-type)
     (cast3c-type-first (cadr ty)))
    ((memq (car ty) '(named-type id))
     (let* ((raw (cadr ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((ud (cast3c-lookup-type-def name)))
         (if ud (cast3c-type-first ud)
             (let ((entry (assoc name *cast3c-enum-types*)))
               (if (and entry (pair? (cdr entry)))
                   (cdr (car (cdr entry)))
                   0))))))
    (else 0)))

(define (cast3c-type-last ty)
  (cond
    ((not (pair? ty)) 0)
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty))
           (width (cadddr ty)))
       (if (number? width)
           (if signed
               (- (expt 2 (- width 1)) 1)
               (- (expt 2 width) 1))
           0)))
    ;; New format: (boolean #f) → 1
    ((eq? (car ty) 'boolean) 1)
    ;; Old format
    ((memq (car ty) '(nat-sugar-type bits-type))
     (let ((w (cast3c-type-width-of ty)))
       (if (number? w) (- (expt 2 w) 1) 0)))
    ((eq? (car ty) 'sbits-type)
     (let ((w (cast3c-type-width-of ty)))
       (if (number? w) (- (expt 2 (- w 1)) 1) 0)))
    ((eq? (car ty) 'bool-type) 1)
    ((eq? (car ty) 'nat-type)
     (cast3c-lit-value (caddr ty) 0))
    ((eq? (car ty) 'int-type)
     (cast3c-lit-value (caddr ty) 0))
    ((eq? (car ty) 'enum-type)
     (let* ((vals (cdr ty)))
       (if (null? vals) 0
           (let ((hit (cast3c-lookup-enum-constant
                       (car (reverse vals)))))
             (if hit (cdr hit) (- (length vals) 1))))))
    ((eq? (car ty) 'represents-type)
     (cast3c-type-last (cadr ty)))
    ((memq (car ty) '(named-type id))
     (let* ((raw (cadr ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((ud (cast3c-lookup-type-def name)))
         (if ud (cast3c-type-last ud)
             (let ((entry (assoc name *cast3c-enum-types*)))
               (if (and entry (pair? (cdr entry)))
                   (let loop ((vs (cdr entry)) (last-v 0))
                     (if (null? vs) last-v
                         (loop (cdr vs) (cdr (car vs)))))
                   0))))))
    (else 0)))

;; val(n, T): integer n → ordinal of type T.
;; For enum types, n is the position (0-based) and we return the
;; encoded integer at that position.  For integer types it's the
;; identity.  Non-resolvable cases pass through.
(define (cast3c-eval-val n ty)
  (cond
    ((not (number? n)) n)
    ((and (pair? ty) (eq? (car ty) 'enum-type))
     (let ((vals (cdr ty)))
       (if (and (>= n 0) (< n (length vals)))
           (let ((hit (cast3c-lookup-enum-constant (list-ref vals n))))
             (if hit (cdr hit) n))
           n)))
    ((and (pair? ty) (eq? (car ty) 'represents-type))
     (cast3c-eval-val n (cadr ty)))
    ((and (pair? ty) (memq (car ty) '(named-type id)))
     (let* ((raw (cadr ty))
            (name (if (symbol? raw) (symbol->string raw) raw)))
       (let ((ud (cast3c-lookup-type-def name)))
         (if ud (cast3c-eval-val n ud)
             ;; If the named type is a registered enum (perhaps with
             ;; a represents encoding), use the position-n value's
             ;; encoding.
             (let ((entry (assoc name *cast3c-enum-types*)))
               (if (and entry (>= n 0) (< n (length (cdr entry))))
                   (cdr (list-ref (cdr entry) n))
                   n))))))
    (else n)))

;; Common width extraction for sized-integer types.
;; Handles both new format (integer CONST? SIGNED? WIDTH INTERVAL)
;; and old format (bits-type W), (nat-sugar-type W), (sbits-type W).
;; Returns a number or #f.
(define (cast3c-type-width-of ty)
  (cond
    ;; New format: (integer CONST? SIGNED? WIDTH INTERVAL)
    ((eq? (car ty) 'integer)
     (let ((w (cadddr ty)))
       (if (number? w) w #f)))
    ;; Old format: width is second element
    (else
     (let ((w (cadr ty)))
       (cond
         ((number? w) w)
         ((and (pair? w) (eq? (car w) 'int-lit) (number? (cadr w))) (cadr w))
         (else #f))))))

;; Extract numeric value from a (int-lit N) sexp or a bare number.
;; Returns default when neither shape matches.
(define (cast3c-lit-value x default)
  (cond
    ((number? x) x)
    ((and (pair? x) (eq? (car x) 'int-lit) (number? (cadr x))) (cadr x))
    ((and (pair? x) (eq? (car x) 'hex-lit) (number? (cadr x))) (cadr x))
    ;; Evaluate simple binary ops on literals (both old and new format)
    ((and (pair? x) (memq (car x) '(sub -)))
     (let ((a (cast3c-lit-value (cadr x) #f))
           (b (cast3c-lit-value (caddr x) #f)))
       (if (and a b) (- a b) default)))
    ((and (pair? x) (memq (car x) '(add +)))
     (let ((a (cast3c-lit-value (cadr x) #f))
           (b (cast3c-lit-value (caddr x) #f)))
       (if (and a b) (+ a b) default)))
    (else default)))

;; Find the index of character ch in string s.  Returns #f if not found.
(define (cast3c-string-index-of s ch)
  (let loop ((i 0))
    (cond
      ((>= i (string-length s)) #f)
      ((char=? (string-ref s i) ch) i)
      (else (loop (+ i 1))))))

;; Substitute all occurrences of (ident "name") or (id sym) with the value
;; in an S-expression tree.  Used for unrolling replicated selections.
(define (cast3c-subst-ident sexp name value)
  (cond
   ((not (pair? sexp)) sexp)
   ;; Old format: Match (ident "name") → (int-lit value)
   ((and (eq? (car sexp) 'ident)
         (pair? (cdr sexp))
         (string? (cadr sexp))
         (string=? (cadr sexp) name))
    (list 'int-lit value))
   ;; New format: Match (id sym) → bare value
   ((and (eq? (car sexp) 'id)
         (pair? (cdr sexp))
         (symbol? (cadr sexp))
         (string=? (symbol->string (cadr sexp)) name))
    value)
   ;; Recurse into all children
   (else (map (lambda (child) (cast3c-subst-ident child name value)) sexp))))

;; ===================================================================
;; 2. Type conversion: CHP-3 types → cspc types
;; ===================================================================

;; Extract width from a type-width sub-expression.
;; - (int-lit N) → N
;; - bare number → number
;; - compound expression (add ..., sub ..., etc.) → convert through
;;   cast3c-convert-expr so cspc sees +, -, * instead of CHP-3 names.
;;   First try to evaluate to a constant; if that fails, return the
;;   converted symbolic expression for cspc to handle.
(define (cast3c-extract-type-width w)
  (cond
   ((number? w) w)
   ((not (pair? w)) w)
   ;; Old format
   ((eq? (car w) 'int-lit) (cadr w))
   ((eq? (car w) 'hex-lit) (cadr w))
   (else
    ;; Compound expression — try constant folding first
    (let ((folded (cast3c-eval-width-expr w)))
      (if folded
          folded
          ;; Not fully resolvable (has generic params) — convert operators
          (cast3c-convert-expr w))))))

(define (cast3c-convert-type ty)
  (cond
    ((not (pair? ty)) ty)

    ;; Unbounded nat/int: (nat-unbounded) / (int-unbounded)
    ;; These use DynamicInt at runtime — empty width list means unbounded.
    ((eq? (car ty) 'nat-unbounded) '(integer #f #f () ()))
    ((eq? (car ty) 'int-unbounded) '(integer #f #t () ()))

    ;; nat[N] shorthand: (nat-sugar-type (int-lit N))
    ((eq? (car ty) 'nat-sugar-type)
     (let ((w (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                  (cadr (cadr ty))
                  (if (number? (cadr ty)) (cadr ty) '()))))
       (list 'integer #f #f w '())))

    ;; int[N] shorthand: (int-sugar-type (int-lit N))
    ((eq? (car ty) 'int-sugar-type)
     (let ((w (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
                  (cadr (cadr ty))
                  (if (number? (cadr ty)) (cadr ty) '()))))
       (list 'integer #f #t w '())))

    ;; nat[lo..hi]: (nat-type lo hi)
    ;;   → (integer #f #f width ())
    ;; Width is computed from the range: ceiling-log2(hi+1) bits
    ;; are needed to represent values 0..hi.  For ranges not starting
    ;; at 0, the width still covers the full unsigned range 0..2^W-1;
    ;; the subrange lower bound is enforced only at the CHP level
    ;; (runtime checks or proof obligations), not by the type width.
    ((eq? (car ty) 'nat-type)
     (let* ((lo (if (pair? (cadr ty)) (cast3c-convert-expr (cadr ty)) (cadr ty)))
            (hi (if (pair? (caddr ty)) (cast3c-convert-expr (caddr ty)) (caddr ty)))
            (width (if (and (number? lo) (number? hi))
                       (cast3c-ceiling-log2 (+ hi 1))
                       '())))
       (list 'integer #f #f width '())))

    ;; int[lo..hi]: (int-type lo hi)
    ;;   → (integer #f #t width ())
    ;; Width for signed: need enough bits to represent both lo and hi
    ;; in two's complement.  ceiling-log2(max(|lo|, |hi|+1)) + 1.
    ((eq? (car ty) 'int-type)
     (let* ((lo (if (pair? (cadr ty)) (cast3c-convert-expr (cadr ty)) (cadr ty)))
            (hi (if (pair? (caddr ty)) (cast3c-convert-expr (caddr ty)) (caddr ty)))
            (width (if (and (number? lo) (number? hi))
                       (cast3c-signed-width lo hi)
                       '())))
       (list 'integer #f #t width '())))

    ;; shared: (shared-type inner) → convert inner type
    ;; Shared variables are M3 variables directly read/written
    ;; (no channel protocol).  The type is just the inner type.
    ((eq? (car ty) 'shared-type)
     (cast3c-convert-type (cadr ty)))

    ;; (id sym) as type reference — same as (named-type ...)
    ((eq? (car ty) 'id)
     (let ((n (cadr ty)))
       (cast3c-convert-type (list 'named-type (if (symbol? n) (symbol->string n) n)))))

    ;; Named type: (named-type "X") → pass through for now
    ;; The elaborator should have resolved these, but if not,
    ;; treat as unbounded integer with a warning.
    ((eq? (car ty) 'named-type)
     (let* ((raw-name (cadr ty))
            (name (if (symbol? raw-name) (symbol->string raw-name) raw-name)))
       ;; Check if it's a registered record type
       (if (assoc name *cast3c-record-types*)
           (list 'structure #f (if (string? name) (string->symbol name) name))
           ;; Check if it's a type-def that resolves to an array or other
           ;; compound type (not just a width)
           (let ((td (assoc name *cast3c-type-defs-table*)))
             (if (and td (pair? (cdr td))
                      (eq? (car (cdr td)) 'array-type))
                 ;; Array type: convert the resolved definition
                 (cast3c-convert-type (cdr td))
                 ;; Check if it's a known type alias (width table)
                 (let ((width-entry (assoc name *cast3c-type-widths*)))
                   (if width-entry
                       (list 'integer #f #f (cdr width-entry) '())
                       (begin
                         (display "cast3c warning: unresolved named type '")
                         (display name)
                         (display "', treating as unbounded integer")
                         (newline)
                         '(integer #f #f () ())))))))))

    ;; Ident as type: (ident "X") — same as named-type but from
    ;; the elaborator's type-def resolution.
    ((eq? (car ty) 'ident)
     (let ((n (cadr ty)))
       (cast3c-convert-type (list 'named-type (if (symbol? n) (symbol->string n) n)))))

    ;; Qualified type: (qualified-type "Mod" "Name")
    ;; Try to resolve via the unqualified name in the type tables.
    ((eq? (car ty) 'qualified-type)
     (let ((name (caddr ty)))
       (cond
         ;; Check record types first
         ((assoc name *cast3c-record-types*)
          (list 'structure #f (if (string? name) (string->symbol name) name)))
         ;; Check type widths
         ((assoc name *cast3c-type-widths*)
          (list 'integer #f #f (cdr (assoc name *cast3c-type-widths*)) '()))
         (else
          (display "cast3c warning: unresolved qualified type '")
          (display (cadr ty))
          (display ".")
          (display name)
          (display "', treating as unbounded integer")
          (newline)
          '(integer #f #f () ())))))

    ;; Instantiated type: (instantiated-type "Gen" (actuals ...))
    ;; The elaborator should resolve generic instantiations before cspc
    ;; sees them.  If one reaches the adapter, warn and pass through.
    ((eq? (car ty) 'instantiated-type)
     (begin
       (display "cast3c warning: unresolved instantiated type '")
       (display (cadr ty))
       (display "', treating as unbounded integer")
       (newline)
       '(integer #f #f () ())))

    ;; Inst-type: (inst-type "Gen" (actuals ...) "Member")
    ;; Same: should be resolved by the elaborator before reaching cspc.
    ((eq? (car ty) 'inst-type)
     (begin
       (display "cast3c warning: unresolved inst-type '")
       (display (cadr ty))
       (display ".")
       (display (cadddr ty))
       (display "', treating as unbounded integer")
       (newline)
       '(integer #f #f () ())))

    ;; Record type → structure (handled later in pack pass)
    ;; When the elaborator inlines a named record type, we try to match
    ;; it back to a registered cast3c record type by field names so that
    ;; cspc can find it in the struct table.
    ((eq? (car ty) 'record-type)
     (let* ((field-names (map (lambda (f)
                                (if (and (pair? f) (eq? (car f) 'field))
                                    (cadr f) ""))
                              (cdr ty)))
            ;; Try to find a matching registered record type
            (match (let loop ((recs *cast3c-record-types*))
                     (cond ((null? recs) #f)
                           ((equal? (map car (cdr (car recs))) field-names)
                            (car (car recs)))  ;; return the name
                           (else (loop (cdr recs))))))
            (struct-name (if match
                             (if (string? match) (string->symbol match) match)
                             'anon)))
       (if match
           ;; Use the named type reference — cspc knows this struct
           (list 'structure #f struct-name)
           ;; Anonymous inline record — build full structure
           (let ((fields (map (lambda (f)
                                (if (and (pair? f) (eq? (car f) 'field))
                                    (list (list 'decl1
                                                (list 'id (string->symbol (cadr f)))
                                                (cast3c-convert-type (caddr f))
                                                'none))
                                    f))
                              (cdr ty))))
             (list 'structure #f 'anon fields)))))

    ;; Array type
    ;; cspc array format: (array extent elemtype)
    ;; where extent is a range pair used by codegen-m3: (cadr extent) = lo,
    ;; (caddr extent) = hi.  We use (range lo hi) to match this convention.
    ;; Handles both (array-type (subrange-type lo hi) elem) and
    ;; (array-type lo hi elem) formats.
    ((eq? (car ty) 'array-type)
     (let* ((bounds (array-type-bounds ty))
            (lo (cast3c-convert-expr (car bounds)))
            (hi (cast3c-convert-expr (cadr bounds)))
            (elem (cast3c-convert-type (caddr bounds))))
       (list (string->symbol "array") (list 'range lo hi) elem)))

    ;; Open array: (open-array-type elem) → unbounded integer (placeholder)
    ((eq? (car ty) 'open-array-type)
     '(integer #f #f () ()))

    ;; Enum type: (enum-type "V1" "V2" ...) → integer with width = ceil-log2(count)
    ;; cspc treats enums as integers with width sufficient for the value count.
    ((eq? (car ty) 'enum-type)
     (let ((count (length (cdr ty))))
       (list 'integer #f #f
             (if (= count 0) 1 (cast3c-ceiling-log2 count)) '())))

    ;; Represents type: (represents-type inner encoding)
    ;; Width depends on the encoding, not the inner enum's ordinal range.
    ((eq? (car ty) 'represents-type)
     (let* ((inner (cadr ty))
            (encoding (caddr ty))
            (enc-name (if (and (pair? encoding)
                               (eq? (car encoding) 'encoding-named))
                          (cadr encoding) #f))
            (count (if (and (pair? inner) (eq? (car inner) 'enum-type))
                       (length (cdr inner)) 0))
            (width (cond
                    ((and (equal? enc-name "onehot") (> count 0)) count)
                    ((and (or (equal? enc-name "ord") (equal? enc-name "gray"))
                          (> count 0))
                     (cast3c-ceiling-log2 count))
                    ;; Explicit encoding: max value determines width
                    ((and (pair? encoding) (pair? (cdr encoding))
                          (pair? (cadr encoding)))
                     (let ((max-val (apply max
                                     (map (lambda (p)
                                            (if (and (pair? p) (pair? (cdr p))
                                                     (number? (cadr p)))
                                                (cadr p) 0))
                                          (cdr encoding)))))
                       (cast3c-ceiling-log2 (+ max-val 1))))
                    ;; Fallback: use inner type's width
                    (else (let ((inner-ty (cast3c-convert-type inner)))
                            (if (and (pair? inner-ty) (eq? (car inner-ty) 'integer))
                                (cadddr inner-ty) '()))))))
       (list 'integer #f #f width '())))

    ;; Channel type: (channel-type data) → convert data type
    ;; cspc uses the channel data type directly.
    ((eq? (car ty) 'channel-type)
     (cast3c-convert-type (cadr ty)))

    ;; Process type: (process-type port...) → pass through
    ((eq? (car ty) 'process-type) ty)

    ;; Port type: (port-type inner) → convert inner
    ((eq? (car ty) 'port-type)
     (cast3c-convert-type (cadr ty)))

    ;; field-access as type reference: (field-access (ident "Mod") "name")
    ;; Resolve qualified type like MipsTypes.word → look up unqualified name.
    ((eq? (car ty) 'field-access)
     (let ((member (caddr ty)))
       (cast3c-convert-type (list 'named-type
                                   (if (symbol? member) (symbol->string member) member)))))

    ;; New format: member-access as type reference: (member-access (id Mod) field)
    ((eq? (car ty) 'member-access)
     (let ((member (caddr ty)))
       (cast3c-convert-type (list 'named-type
                                   (if (symbol? member) (symbol->string member) member)))))

    ;; Ghost types: option, map, seq → unbounded integer (placeholder)
    ;; Ghost state is not compiled; these are elaboration-time only.
    ((memq (car ty) '(option-type map-type seq-type))
     '(integer #f #f () ()))

    ;; Set type: set of EnumType → bits[N] where N = number of enum values.
    ;; Sets are represented as bitmasks — native Word operations throughout.
    ;; (set-type (ident "color")) or (set-type (named-type "color"))
    ((eq? (car ty) 'set-type)
     (let* ((base-ty (cadr ty))
            (type-name (cast3c-resolve-type-name base-ty))
            (count (if type-name (cast3c-enum-count type-name) 0)))
       (if (> count 0)
           (list 'integer #f #f count '())
           ;; Unknown base type: fall back to unbounded
           '(integer #f #f () ()))))

    ;; Default: pass through (integer, boolean, string, and other
    ;; cspc-format types are already correct)
    (else ty)))

;; Helper: ceiling of log2(n), minimum 1
(define (cast3c-ceiling-log2 n)
  (if (<= n 1) 1
      (let loop ((bits 0) (val 1))
        (if (>= val n) bits
            (loop (+ bits 1) (* val 2))))))

;; Helper: compute two's-complement bit width for signed range [lo..hi].
;; Negative values need |lo| representable (two's complement: -2^(W-1)),
;; positive values need hi+1 representable (two's complement: 2^(W-1)-1).
;; Result: smallest W such that -2^(W-1) <= lo and hi <= 2^(W-1)-1.
(define (cast3c-signed-width lo hi)
  (let* ((neg-need (if (< lo 0) (cast3c-ceiling-log2 (- lo)) 0))
         (pos-need (if (> hi 0) (cast3c-ceiling-log2 (+ hi 1)) 0))
         (data-bits (max neg-need pos-need)))
    (max 1 (+ data-bits 1))))


;; ===================================================================
;; 3. Statement conversion: CHP-3 statements → cspc statements
;; ===================================================================

;; Check if a guard list is a single replicated guard with runtime bounds.
;; Returns the replicated guard node if so, #f otherwise.
(define (cast3c-check-single-runtime-repl guard-list)
  (and (= (length guard-list) 1)
       (pair? (car guard-list))
       (memq (car (car guard-list))
             '(repl-det-guard repl-nondet-guard repl-if repl-nondet-if))
       (let* ((g (car guard-list))
              (range-node (caddr g))
              (lo (cast3c-lit-value (cadr range-node) #f))
              (hi (cast3c-lit-value (caddr range-node) #f)))
         (if (and lo hi) #f g))))

;; Runtime replicated selection: when the iteration bound is not a
;; compile-time constant, emit a (runtime-repl-if ...) IR node that
;; the cspc pipeline (selection.scm) handles.  The pipeline determines
;; whether this is local or waiting (channel-dependent) and emits the
;; appropriate pattern — sequential-loop for local, or the full
;; lock/waitfor/retry reference pattern for waiting.
;;
;; Input:  (repl-det-sel "i" (range lo hi) (guard expr body))
;; Output: (runtime-repl-if idx (range lo' hi') guard-expr' body-stmt')
;;
;; The loop variable becomes a cspc symbol; the guard and body
;; templates are converted with idx-name left as a variable reference
;; (not substituted with a constant, since we can't enumerate values).
(define (cast3c-emit-runtime-repl-sel idx-name range-node guard-template sel-type)
  (let* ((idx-sym   (string->symbol idx-name))
         (lo-expr   (cast3c-convert-expr (cadr range-node)))
         (hi-expr   (cast3c-convert-expr (caddr range-node)))
         (converted (cast3c-convert-guard guard-template))
         (guard-expr (car converted))
         (body-stmt  (cadr converted)))
    (list 'runtime-repl-if
          idx-sym
          (list 'range lo-expr hi-expr)
          guard-expr
          body-stmt)))
(define (cast3c-convert-stmt stmt)
  (cond
    ((not (pair? stmt))
     (if (and (symbol? stmt) (eq? stmt 'skip)) 'skip 'skip))
    ((null? stmt) 'skip)

    ;; CHP block: (chp-block stmt) -- unwrap the block wrapper
    ((eq? (car stmt) 'chp-block)
     (cast3c-convert-stmt (cadr stmt)))

    ;; Sequential composition: recurse on children as statements
    ((eq? (car stmt) 'sequence)
     (cons 'sequence (map cast3c-convert-stmt (cdr stmt))))

    ;; Parallel composition: recurse on children as statements
    ((eq? (car stmt) 'parallel)
     (cons 'parallel (map cast3c-convert-stmt (cdr stmt))))

    ;; Sequential counted loop: <i : N : body> (runtime M3 FOR).
    ;; Parser emits (elab-loop "i" (range lo hi) body).  cspc has a
    ;; native (sequential-loop idxvar range stmt) form; translate
    ;; straight through, giving cspc's loops.scm + convert.scm the
    ;; shape they expect (idxvar is a bare symbol, not (id x)).
    ((memq (car stmt) '(elab-loop sequential-loop))
     (let* ((idx-name (string->symbol (cadr stmt)))
            (range    (caddr stmt))
            (body     (cadddr stmt)))
       (list 'sequential-loop
             idx-name
             (list 'range
                   (cast3c-convert-expr (cadr range))
                   (cast3c-convert-expr (caddr range)))
             (cast3c-convert-stmt body))))

    ;; Parallel replication: <,i : N : body>.  Elaboration-time expansion;
    ;; cspc unrolls (parallel-loop idxvar range stmt) into N parallel
    ;; instances at compile time (cspc/src/loops.scm + blocking.scm).
    ((memq (car stmt) '(elab-par-loop parallel-loop))
     (let* ((idx-name (string->symbol (cadr stmt)))
            (range    (caddr stmt))
            (body     (cadddr stmt)))
       (list 'parallel-loop
             idx-name
             (list 'range
                   (cast3c-convert-expr (cadr range))
                   (cast3c-convert-expr (caddr range)))
             (cast3c-convert-stmt body))))

    ;; Repetition: (loop body) or (do ...) → (do (#t body'))
    ;; CHP-3's *[body] is an infinite loop with exit via guards.
    ;; cspc's (do (guard body)...) with guard=#t (always true) is the same.
    ((memq (car stmt) '(loop do nondet-do))
     (let ((body (cast3c-convert-stmt (cadr stmt))))
       (cond
         ;; N=0: body is skip or abort (zero guards).  Do-loop with no
         ;; guards exits immediately — all guards are vacuously false.
         ((eq? body 'skip) 'skip)
         ((and (pair? body) (eq? (car body) 'eval)
               (pair? (cadr body)) (eq? (car (cadr body)) 'call-intrinsic))
          'skip)  ;; abort in selection context → skip in loop context
         ;; Body is a sel (if): extract guards for do-loop.
         ((and (pair? body) (eq? (car body) 'if))
          (cons 'do (cdr body)))
         ;; Body is something else: wrap as infinite loop.
         (else (list 'do (list #t body))))))

    ;; Deterministic selection: (if (guard cond body) ...)
    ;; Guard lists may contain repl-det-guard / repl-nondet-guard elements
    ;; which are expanded inline before conversion.
    ((eq? (car stmt) 'if)
     (let ((runtime-repl (cast3c-check-single-runtime-repl (cdr stmt))))
       (if runtime-repl
           (cast3c-emit-runtime-repl-sel
            (cadr runtime-repl) (caddr runtime-repl)
            (cadddr runtime-repl) 'if)
           (let ((guards (cast3c-expand-and-convert-guards (cdr stmt))))
             (if (null? guards)
                 ;; N=0: zero guards.  Selection with no guards aborts
                 ;; (no guard can become true).  Do-loop context catches
                 ;; this and converts to skip (loop exits immediately).
                 (list 'eval (list 'call-intrinsic 'assert #f))
                 (cons 'if guards))))))

    ;; Nondeterministic selection: treat as deterministic if.
    ((eq? (car stmt) 'nondet-if)
     (let ((runtime-repl (cast3c-check-single-runtime-repl (cdr stmt))))
       (if runtime-repl
           (cast3c-emit-runtime-repl-sel
            (cadr runtime-repl) (caddr runtime-repl)
            (cadddr runtime-repl) 'if)
           (let ((guards (cast3c-expand-and-convert-guards (cdr stmt))))
             (if (null? guards)
                 (list 'eval (list 'call-intrinsic 'assert #f))
                 (cons 'if guards))))))

    ;; Replicated selection (single-guard, treated as deterministic):
    ;; New format: repl-if
    ((memq (car stmt) '(repl-sel repl-if))
     (let* ((idx-name (cadr stmt))
            (range-node (caddr stmt))
            (guard-template (cadddr stmt))
            (lo (cast3c-lit-value (cadr range-node) #f))
            (hi (cast3c-lit-value (caddr range-node) #f)))
       (if (and lo hi)
           (if (> lo hi)
               (list 'eval (list 'call-intrinsic 'assert #f))  ;; N=0: abort
               (let ((guards
                      (let loop ((i lo) (acc '()))
                        (if (> i hi) (reverse acc)
                            (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                                   (converted (cast3c-convert-guard substituted)))
                              (loop (+ i 1) (cons converted acc)))))))
                 (cons 'if guards)))
           (cast3c-emit-runtime-repl-sel
            idx-name range-node guard-template 'if))))

    ;; Replicated deterministic selection:
    ;; (repl-det-sel "i" (range lo hi) (guard expr body))
    ((memq (car stmt) '(repl-det-sel))
     (let* ((idx-name (cadr stmt))
            (range-node (caddr stmt))
            (guard-template (cadddr stmt))
            (lo (cast3c-lit-value (cadr range-node) #f))
            (hi (cast3c-lit-value (caddr range-node) #f)))
       (if (and lo hi)
           (if (> lo hi)
               (list 'eval (list 'call-intrinsic 'assert #f))  ;; N=0: abort
               (let ((guards
                      (let loop ((i lo) (acc '()))
                        (if (> i hi) (reverse acc)
                            (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                                   (converted (cast3c-convert-guard substituted)))
                              (loop (+ i 1) (cons converted acc)))))))
                 (cons 'if guards)))
           (cast3c-emit-runtime-repl-sel
            idx-name range-node guard-template 'if))))

    ;; Replicated nondeterministic selection:
    ;; (repl-nondet-sel "i" (range lo hi) (guard expr body))
    ((memq (car stmt) '(repl-nondet-sel repl-nondet-if))
     (let* ((idx-name (cadr stmt))
            (range-node (caddr stmt))
            (guard-template (cadddr stmt))
            (lo (cast3c-lit-value (cadr range-node) #f))
            (hi (cast3c-lit-value (caddr range-node) #f)))
       (if (and lo hi)
           (if (> lo hi)
               (list 'eval (list 'call-intrinsic 'assert #f))  ;; N=0: abort
               (let ((guards
                      (let loop ((i lo) (acc '()))
                        (if (> i hi) (reverse acc)
                            (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                                   (converted (cast3c-convert-guard substituted)))
                              (loop (+ i 1) (cons converted acc)))))))
                 (cons 'nondet-if guards)))
           (cast3c-emit-runtime-repl-sel
            idx-name range-node guard-template 'nondet-if))))

    ;; Bare replicated guard as statement (appears in do-loop bodies):
    ;; (repl-det-guard "i" range (guard expr body))
    ;; Treat as a single-guard replicated selection.
    ((memq (car stmt) '(repl-det-guard repl-nondet-guard))
     (let* ((idx-name (cadr stmt))
            (range-node (caddr stmt))
            (guard-template (cadddr stmt))
            (lo (cast3c-lit-value (cadr range-node) #f))
            (hi (cast3c-lit-value (caddr range-node) #f)))
       (if (and lo hi)
           (if (> lo hi)
               (list 'eval (list 'call-intrinsic 'assert #f))  ;; N=0: abort
               (let ((guards
                      (let loop ((i lo) (acc '()))
                        (if (> i hi) (reverse acc)
                            (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                                   (converted (cast3c-convert-guard substituted)))
                              (loop (+ i 1) (cons converted acc)))))))
                 (cons 'if guards)))
           (cast3c-emit-runtime-repl-sel
            idx-name range-node guard-template 'if))))

    ;; Send: (send port-expr val-expr) → (send port' val')
    ;; Port-array: (send (array-access (ident "R") (int-lit K)) val)
    ;;   → (send (id R_K) val')
    ((eq? (car stmt) 'send)
     (list 'send
           (cast3c-convert-port-designator (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Receive: (recv port-expr var-expr) → (recv port' var')
    ;; Port-array: (recv (array-access (ident "L") (int-lit K)) var)
    ;;   → (recv (id L_K) var')
    ((eq? (car stmt) 'recv)
     (list 'recv
           (cast3c-convert-port-designator (cadr stmt))
           (cast3c-convert-expr (caddr stmt))))

    ;; Assignment: (assign lhs rhs) → (assign lhs' rhs')
    ;; Special case: (assign lhs (unpack rhs)) → (eval (call-intrinsic unpack lhs' rhs'))
    ;; Special case: (assign lhs (pack rhs))   → (assign lhs' (call-intrinsic pack rhs'))
    ;; Special case: (assign lhs (abstract/decode var)) with non-ordinal encoding
    ;;   → (local-if ((== var enc0) (assign lhs 0)) ... (else (assign lhs 0)))
    ;; cspc's codegen-m3 expects unpack as (call-intrinsic unpack STRUCT-DEST RAW-SRC)
    ;; and pack as (call-intrinsic pack ...).
    ((eq? (car stmt) 'assign)
     (let ((rhs (caddr stmt)))
       (cond
         ;; unpack: emit as (eval (call-intrinsic unpack dest src))
         ((and (pair? rhs) (eq? (car rhs) 'unpack))
          (list 'eval (list 'call-intrinsic 'unpack
                            (cast3c-convert-expr (cadr stmt))
                            (cast3c-convert-expr (cadr rhs)))))
         ;; pack: emit as (assign lhs (call-intrinsic pack src))
         ((and (pair? rhs) (eq? (car rhs) 'pack))
          (list 'assign
                (cast3c-convert-expr (cadr stmt))
                (list 'call-intrinsic 'pack
                      (cast3c-convert-expr (cadr rhs)))))
         ;; abstract/decode with non-literal arg → local-if decoding chain
         ;; Guards use (== val enc) which m3-compile-value handles as M3
         ;; BOOLEAN (via the comparison support added to m3-compile-value).
         ((and (pair? rhs)
               (memq (car rhs) '(abstract decode))
               (let ((type-name
                      (if (> (length rhs) 2)
                          (cast3c-resolve-type-name (caddr rhs))
                          (cast3c-lookup-var-repr-type (cadr rhs)))))
                 (and type-name
                      (not (cast3c-enum-is-ordinal? type-name))
                      type-name)))
          => (lambda (type-name)
               (let* ((val-expr (cast3c-convert-expr (cadr rhs)))
                      (m3-lhs  (cast3c-convert-expr (cadr stmt)))
                      (table   (cast3c-enum-encoding-table type-name)))
                 (if (number? val-expr)
                     ;; Constant: resolve statically
                     (let ((ord (cast3c-enum-encoding-to-ordinal type-name val-expr)))
                       (if ord
                           (list 'assign m3-lhs ord)
                           ;; Invalid encoding: emit runtime assert(false)
                           (list 'eval (list 'call-intrinsic 'assert #f
                                        (string-append "decode: invalid encoding "
                                                       (number->string val-expr))))))
                     ;; Variable: emit local-if with comparison guards
                     (cons 'local-if
                           (append
                            (map (lambda (entry)
                                   (list (list '== val-expr (cdr entry))
                                         (list 'assign m3-lhs (car entry))))
                                 table)
                            (list (list 'else
                                        (list 'assign m3-lhs 0)))))))))
         ;; Normal assignment
         (else
          (list 'assign
                (cast3c-convert-expr (cadr stmt))
                (cast3c-convert-expr (caddr stmt)))))))

    ;; Variable declaration: (var-decl "name" type)
    ;;   → (var1 (decl1 (id name) type' none))
    ;; cspc uses var1/decl1, not var/decl.  The var form requires
    ;; desugaring through the M3 AST round-trip (desugar-stmt) which
    ;; we skip.  var1 is the post-desugar form that all passes expect.
    ((eq? (car stmt) 'var-decl)
     (let ((name (string->symbol (cadr stmt)))
           (ty   (cast3c-convert-type (caddr stmt))))
       ;; Track represents-type variables for abstract() inference
       (cast3c-register-var-repr-type! (cadr stmt) (caddr stmt))
       (list 'var1 (list 'decl1 (list 'id name) ty 'none))))

    ;; Variable declaration with init: (var-decl-init "name" type val)
    ;;   → (sequence (var1 (decl1 (id name) type' none))
    ;;              (assign (id name) val'))
    ;; cspc's var1 has no init slot; initialization is a separate assign.
    ((eq? (car stmt) 'var-decl-init)
     (let ((name (string->symbol (cadr stmt)))
           (ty   (cast3c-convert-type (caddr stmt)))
           (val  (cast3c-convert-expr (cadddr stmt))))
       ;; For array-typed vars initialized to 0, skip the assignment —
       ;; M3 arrays are zero-initialized by default, and cspc's
       ;; m3-compile-array-assign can't handle scalar RHS.
       (if (and (pair? ty) (eq? (car ty) 'array)
                (or (equal? val 0) (equal? val '())))
           (list 'var1 (list 'decl1 (list 'id name) ty 'none))
           (list 'sequence
                 (list 'var1 (list 'decl1 (list 'id name) ty 'none))
                 (list 'assign (list 'id name) val)))))

    ;; Discard-assign: _ := expr → (eval expr)
    ;; Evaluates expr for side effects, discards the result.
    ;; Used to call function procedures without consuming the return value.
    ((eq? (car stmt) 'discard-assign)
     (list 'eval (cast3c-convert-expr (cadr stmt))))

    ;; Receive-discard: (recv-discard port) → (recv port (id _discard))
    ;; CHP-3: `Chan?` discards the received value.  cspc needs a target.
    ((eq? (car stmt) 'recv-discard)
     (list 'recv
           (cast3c-convert-port-designator (cadr stmt))
           (list 'id '_discard)))

    ;; Post-increment: (post-inc lv) → (assign lv (+ lv 1))
    ((eq? (car stmt) 'post-inc)
     (let ((lv (cast3c-convert-expr (cadr stmt))))
       (list 'assign lv (list '+ lv 1))))

    ;; Post-decrement: (post-dec lv) → (assign lv (- lv 1))
    ((eq? (car stmt) 'post-dec)
     (let ((lv (cast3c-convert-expr (cadr stmt))))
       (list 'assign lv (list '- lv 1))))

    ;; Skip
    ((eq? (car stmt) 'skip)
     'skip)

    ;; Ghost statements: drop entirely (ghost state is not compiled)
    ((eq? (car stmt) 'ghost-assign)
     'skip)
    ((eq? (car stmt) 'ghost-var-decl)
     'skip)
    ((eq? (car stmt) 'ghost-var-decl-init)
     'skip)

    ;; Pragma: synthesis directives, not for simulation/compilation
    ((eq? (car stmt) 'pragma)
     'skip)

    ;; procedure-skeleton: marker for skeleton func-tbl entries.
    ;; Should never appear in real code, but if it does (e.g.,
    ;; from hoisted func-defs), just skip it.
    ((eq? (car stmt) 'procedure-skeleton)
     'skip)

    ;; func-def / func-forward inside a body: skip (already handled
    ;; by cast3c-compile-all-procedures, not a statement)
    ((memq (car stmt) '(func-def func-forward))
     'skip)

    ;; type-def / const-def / task-def inside a body: skip
    ;; (already processed by the elaborator or driver's type-defs pass)
    ((memq (car stmt) '(type-def const-def task-def))
     'skip)

    ;; Eval: (eval expr) — already in cspc format (from new parser).
    ;; Convert the inner expression and pass through.
    ((eq? (car stmt) 'eval)
     (list 'eval (cast3c-convert-expr (cadr stmt))))

    ;; CHP block: (chp body) → convert body
    ((eq? (car stmt) 'chp)
     (cast3c-convert-stmt (cadr stmt)))

    ;; Block (M3-style): (block (decls ...) (body ...))
    ;; Convert decls + body into a flat sequence.
    ((eq? (car stmt) 'block)
     (let ((decls-node (cast3c-assq-from-list stmt 'decls))
           (body-node  (cast3c-assq-from-list stmt 'body)))
       (let ((decl-stmts (if decls-node
                              (map cast3c-convert-stmt (cdr decls-node))
                              '()))
             (body-stmts (if body-node
                              (map cast3c-convert-stmt (cdr body-node))
                              '())))
         (cons 'sequence (append decl-stmts body-stmts)))))

    ;; chp-block: var...begin...end block with lexical scope.
    ;; The inner stmt is typically (seq (var-decl ...) ... (seq body...)).
    ;; For CHP-3 scoping: hoist var-decls, emit re-initialization
    ;; assignments at the scope entry point so loop iterations get
    ;; fresh values. cspc's uniquify-stmt handles name collisions.
    ((eq? (car stmt) 'chp-block)
     (let ((inner (cadr stmt)))
       ;; Extract var-decl nodes and body from a (seq decl... body) pattern.
       ;; If inner is a seq whose elements start with var-decl/var-decl-init,
       ;; insert re-init assignments for each declared var.
       (if (and (pair? inner) (memq (car inner) '(seq sequence)))
           (let collect ((items (cdr inner)) (decls '()) (body-items '()))
             (if (null? items)
                 ;; All items processed — emit: decls + re-inits + body
                 (let* ((converted-decls
                         (map cast3c-convert-stmt (reverse decls)))
                        (reinits
                         (filter
                          (lambda (x) (not (eq? x 'skip)))
                          (map (lambda (d)
                                 (let* ((name (string->symbol (cadr d)))
                                        (has-init (eq? (car d) 'var-decl-init))
                                        (ty (caddr d))
                                        (is-compound (and (pair? ty)
                                                          (memq (car ty)
                                                                '(array-type record-type)))))
                                   (cond
                                     (has-init
                                      ;; Re-init to the declared init value
                                      (list 'assign (list 'id name)
                                            (cast3c-convert-expr (cadddr d))))
                                     (is-compound
                                      ;; Skip re-init for arrays/records
                                      ;; (can't assign 0 to aggregate types)
                                      'skip)
                                     (else
                                      ;; Re-init to zero (type default)
                                      (list 'assign (list 'id name) 0)))))
                               (reverse decls))))
                        (converted-body
                         (map cast3c-convert-stmt (reverse body-items))))
                   (cons 'sequence
                         (append converted-decls reinits converted-body)))
                 ;; Separate leading decls from body
                 (if (and (pair? (car items))
                          (memq (car (car items))
                                '(var-decl var-decl-init var-decl-infer)))
                     (collect (cdr items) (cons (car items) decls) body-items)
                     ;; Rest is body
                     (collect '() decls (append (reverse items) body-items)))))
           ;; Not a seq — just convert the inner stmt
           (cast3c-convert-stmt inner))))

    ;; Procedure/task call as statement:
    ;; (call "name" arg...) → (eval (apply (id name) arg...))
    ;; Also handles: (call (ident "name") arg...) from CHP parser
    ;; and (call-qualified "Mod" "name" arg...)
    ;; and (call-lvalue lvalue arg...)
    ((memq (car stmt) '(call call-qualified call-lvalue))
     (list 'eval (cast3c-convert-expr stmt)))

    ;; Default: unknown statement node — warn and try as expression
    (else
     (display "cast3c warning: unknown statement node '")
     (display (car stmt))
     (display "'")
     (newline)
     (list 'eval (cast3c-convert-expr stmt)))))

;; Convert a port designator expression.  For port arrays,
;; emit (array-access (id NAME) INDEX) — the native format cspc expects.
;; Port arrays are first-class in the cspc pipeline (CspPort.NewArray).
;; For scalar ports, falls through to the normal cast3c-convert-expr.
(define (cast3c-convert-port-designator expr)
  (cond
    ;; Port array access: (array-access BASE INDEX) — emit native cspc form.
    ;; BASE is (ident "R") or (id R); INDEX is (int-lit K) or (ident "i") etc.
    ((and (pair? expr) (eq? (car expr) 'array-access))
     (list 'array-access
           (cast3c-port-name-to-id (cadr expr))
           (cast3c-convert-expr (caddr expr))))
    ;; Scalar port or other expression
    (else (cast3c-convert-expr expr))))

;; Convert a port name node to cspc (id SYM) form.
(define (cast3c-port-name-to-id name-expr)
  (cond
    ((and (pair? name-expr) (eq? (car name-expr) 'ident)
          (string? (cadr name-expr)))
     (list 'id (string->symbol (cadr name-expr))))
    ((and (pair? name-expr) (eq? (car name-expr) 'id))
     name-expr)
    (else (cast3c-convert-expr name-expr))))

;; Convert a guard clause from CHP-3 to cspc format.
;; CHP-3: (guard cond-expr body-stmt) or (else-guard body-stmt)
;; cspc:  (cond-expr' body-stmt') or (else body-stmt')
(define (cast3c-convert-guard g)
  (cond
    ;; Legacy tagged guard: (guard expr body)
    ((and (pair? g) (eq? (car g) 'guard))
     (list (cast3c-convert-expr (cadr g))
           (cast3c-convert-stmt (caddr g))))
    ;; Else guard (both legacy and cspc): (else-guard body) or (else body)
    ((and (pair? g) (memq (car g) '(else-guard else)))
     (list 'else (cast3c-convert-stmt (cadr g))))
    ;; cspc bare-pair guard: (expr body) — already in target format,
    ;; just recurse into sub-expressions
    ((and (pair? g) (pair? (car g)))
     (list (cast3c-convert-expr (car g))
           (cast3c-convert-stmt (cadr g))))
    ;; cspc bare-pair guard with atomic expr: (#t body) or (sym body)
    ((and (pair? g) (pair? (cdr g))
          (or (boolean? (car g)) (symbol? (car g)) (number? (car g))))
     (list (car g) (cast3c-convert-stmt (cadr g))))
    (else
     (list #t (cast3c-convert-stmt g)))))

;; Expand replicated guard elements and convert all guards.
;; Handles repl-det-guard / repl-nondet-guard by unrolling them
;; to individual converted guards, interleaved with plain guards.
(define (cast3c-expand-and-convert-guards guard-list)
  (let loop ((gs guard-list) (acc '()))
    (if (null? gs)
        (reverse acc)
        (let ((g (car gs)))
          (if (and (pair? g)
                   (memq (car g) '(repl-det-guard repl-nondet-guard
                                   repl-if repl-nondet-if)))
              ;; Expand replicated guard: unroll lo..hi
              (let* ((idx-name (cadr g))
                     (range-node (caddr g))
                     (guard-template (cadddr g))
                     (lo (cast3c-lit-value (cadr range-node) 0))
                     (hi (cast3c-lit-value (caddr range-node) 0))
                     (expanded
                      (let iloop ((i lo) (eacc '()))
                        (if (> i hi) (reverse eacc)
                            (let* ((substituted (cast3c-subst-ident guard-template idx-name i))
                                   (converted (cast3c-convert-guard substituted)))
                              (iloop (+ i 1) (cons converted eacc)))))))
                (loop (cdr gs) (append (reverse expanded) acc)))
              ;; Plain guard or else-guard
              (loop (cdr gs) (cons (cast3c-convert-guard g) acc)))))))

;; Helper: find the first element in a list whose car matches tag
(define (cast3c-assq-from-list lst tag)
  (cond
    ((null? lst) #f)
    ((not (pair? lst)) #f)
    ((and (pair? (car lst)) (eq? (caar lst) tag))
     (car lst))
    (else (cast3c-assq-from-list (cdr lst) tag))))


;; ===================================================================
;; 4. Port conversion: CHP-3 ports → cspc port info
;; ===================================================================

;; Convert a CHP-3 port to cspc variable declaration format.
;; CHP-3: (port "Name" direction type)
;; cspc:  (decl1 (id Name) type' direction)
(define (cast3c-convert-port port)
  (cond
    ((and (pair? port) (eq? (car port) 'port))
     (let ((name (string->symbol (cadr port)))
           (dir  (case (caddr port)
                   ((-) 'in)
                   ((+) 'out)
                   ((+-) 'inout)
                   (else 'none)))
           (ty   (cast3c-convert-type (cadddr port))))
       (list 'decl1 (list 'id name) ty dir)))
    ;; Strap port: (strap-port "Name" - type)
    ;; Treated as a shared (pseudo-static) input in cspc.
    ((and (pair? port) (eq? (car port) 'strap-port))
     (let ((name (string->symbol (cadr port)))
           (ty   (cast3c-convert-type (cadddr port))))
       (list 'decl1 (list 'id name) ty 'in)))
    (else port)))


;; ===================================================================
;; 5. Top-level: convert a flat-design process to cspc format
;; ===================================================================

;; Convert a single process from the flat-design.
;; Input:  (process "ModName" "TypeName" (ports ...) (chp body))
;; Output: ("ModName" . cspc-body)
;;   where cspc-body is in cspc's (sequence ...) format
(define (cast3c-convert-process proc)
  (if (and (pair? proc) (eq? (car proc) 'process))
      (let* ((mod-name (cadr proc))
             (type-name (caddr proc))
             (ports-node (cadddr proc))
             (chp-body (let find ((items (cast3c-cddddr proc)))
                         (cond
                           ((null? items) '(skip))
                           ((and (pair? (car items))
                                 (eq? (caar items) 'chp))
                            (cadar items))
                           (else (find (cdr items))))))
             ;; Convert the CHP body
             (body (cast3c-convert-stmt chp-body))
             ;; Build port definitions for cellinfo
             (port-defs
              (if (and (pair? ports-node) (eq? (car ports-node) 'ports))
                  (map (lambda (p)
                         (if (and (pair? p) (eq? (car p) 'port))
                             (let ((pname (cadr p))
                                   (pdir (caddr p))
                                   (ptype (cadddr p)))
                               (list 'port-definition
                                     (string->symbol pname)
                                     (if (equal? pdir '+) 'out 'in)
                                     (list 'node #f
                                           (cast3c-type-bit-width ptype))))
                             p))
                       (cdr ports-node))
                  '()))
             ;; Build the (csp ...) block wrapping the body
             ;; Format: (csp funcs structs refparents declparents inits text)
             ;; Positions: 0=csp 1=funcs 2=structs 3=refparents
             ;;            4=declparents 5=inits 6=text
             (the-text
              (if (and (pair? body) (eq? (car body) 'sequence))
                  body
                  (list 'sequence body)))
             (csp-block
              (list 'csp '() '() '() '() '() the-text))
             ;; Build cellinfo
             (cell-name (string-append mod-name "." type-name))
             (cellinfo
              (list 'cellinfo cell-name cell-name '() port-defs)))
        ;; Return the cell in cspc's expected format:
        ;; (name csp-block cellinfo)
        (list cell-name csp-block cellinfo))
      (list "?" '(csp () () () () (sequence (skip)) ())
            '(cellinfo "?" "?" () ()))))

;; cddddr helper
(define (cast3c-cddddr x) (cdr (cdddr x)))

;; Convert an entire flat-design to a list of (name . cspc-body) pairs.
(define (cast3c-convert-flat-design design)
  (if (and (pair? design) (eq? (car design) 'flat-design))
      (map cast3c-convert-process
           (filter (lambda (entry)
                     (and (pair? entry) (eq? (car entry) 'process)))
                   (cdr design)))
      (error "Expected (flat-design ...)")))


;; ===================================================================
;; 6. Convenience: convert a cast3-file (parsed, not elaborated)
;; ===================================================================

;; For Phase A testing, we often have the parsed (cast3-file ...)
;; directly from cast3fe, not a (flat-design ...) from the elaborator.
;; This function extracts the process body from a cast3-file.

(define (cast3c-convert-cast3-file sexp)
  ;; Find the module, then the reveal, then the process, then the chp body.
  (define (find-chp-body node)
    (cond
      ((not (pair? node)) #f)
      ((eq? (car node) 'chp) (cadr node))
      (else
       (let loop ((children (cdr node)))
         (if (null? children) #f
             (or (find-chp-body (car children))
                 (loop (cdr children))))))))

  ;; Port declarations are NOT included in the text.  They belong
  ;; in cellinfo, which is built separately by cast3c-build-cellinfo.

  (let ((chp-body (find-chp-body sexp)))
    (if chp-body
        (cast3c-convert-stmt chp-body)
        (error "No CHP body found in cast3-file"))))


;; ===================================================================
;; 7. Main entry point
;; ===================================================================

;; Convert a CHP-3 CHP body S-expression to cspc statement format.
;; This is the primary entry point for the adapter.
(define (chp3-to-cspc sexp)
  (cond
    ((and (pair? sexp) (eq? (car sexp) 'flat-design))
     (cast3c-convert-flat-design sexp))
    ((and (pair? sexp) (eq? (car sexp) 'cast3-file))
     (cast3c-convert-cast3-file sexp))
    (else
     ;; Assume it's a raw CHP statement
     (cast3c-convert-stmt sexp))))

(display "cast3c-adapter.scm loaded.")
(newline)
