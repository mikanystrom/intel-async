;;; interp.scm — CHP-3 interpreter for CAST-3
;;;
;;; Takes an elaborated S-expression (flat-design ...) and executes
;;; CHP processes concurrently using blocking rendezvous channels.
;;;
;;; FCSP semantics:
;;;   - Channels: point-to-point, blocking rendezvous
;;;   - Send (!): blocks until receiver ready
;;;   - Receive (?): blocks until sender ready
;;;   - Selection: [g1 -> s1 : g2 -> s2] — deterministic (at most one true)
;;;   - Repetition: *[g1 -> s1 : g2 -> s2] — repeat until no guard true
;;;   - Parallel: s1, s2 — concurrent composition
;;;   - Sequential: s1; s2
;;;   - Probe (#ch): true if communication would not block
;;;   - Abort: checked runtime error
;;;
;;; Assignment rules:
;;;   - nat/int: checked — error if out of range
;;;   - bits/sbits: truncating — take low W bits
;;;
;;; Scheduling: round-robin interleaving of ready processes.
;;;
;;; Usage (from mscheme):
;;;   (load "interp.scm")
;;;   (interp-file "tests/buffer.cast3")

;; Source directory for resolving relative file paths (e.g., readHexInts).
;; Set by the test runner or caller before invoking interp-design.
(define *interp-source-dir* ".")

;; ====================================================================
;; 1. Channel implementation
;; ====================================================================

;; A channel is a mutable cell:
;;   state = 'empty | ('pending-send val sender-cont) | ('pending-recv receiver-cont)
;; Rendezvous: when both sides meet, transfer happens immediately.

(define (make-channel name)
  (list 'channel name 'empty))  ; (channel "name" state)

(define (channel-name ch) (cadr ch))
(define (channel-state ch) (caddr ch))
(define (channel-set-state! ch st)
  (set-car! (cddr ch) st))

;; Generic value display for channel traces (handles records, lists, ints)
(define (value->string v)
  (cond
    ((number? v) (number->string v))
    ((string? v) v)
    ((boolean? v) (if v "true" "false"))
    ((symbol? v) (symbol->string v))
    ((and (pair? v) (pair? (car v))
          (or (string? (caar v)) (symbol? (caar v))))
     (string-append "{"
       (let loop ((ps v) (acc ""))
         (if (null? ps) acc
             (let* ((key (if (symbol? (caar ps))
                             (symbol->string (caar ps))
                             (caar ps)))
                    (entry (string-append key "=" (value->string (cdar ps)))))
               (loop (cdr ps)
                     (if (string=? acc "") entry
                         (string-append acc "," entry))))))
       "}"))
    ((pair? v) (string-append "[list:" (number->string (length v)) "]"))
    (else "#<value>")))

;; ====================================================================
;; 2. Process / coroutine state
;; ====================================================================

;; A process is: (process name env continuation status)
;; status = 'ready | 'blocked | 'done
;; continuation = thunk that, when called, runs the next step
;; env = association list of (name . value) pairs

(define (make-process name env cont)
  (list 'process name env cont 'ready))

(define (proc-name p) (cadr p))
(define (proc-env p) (caddr p))
(define (proc-cont p) (cadddr p))
(define (proc-status p) (car (cddddr p)))
(define (proc-set-env! p e) (set-car! (cddr p) e))
(define (proc-set-cont! p c) (set-car! (cdddr p) c))
(define (proc-set-status! p s) (set-car! (cddddr p) s))

(define (cddddr x) (cdr (cdddr x)))

;; ====================================================================
;; 3. Environment interface and hash-table implementation
;; ====================================================================
;;
;; The environment interface is a set of procedures used by eval-expr
;; and interp-stmt.  The interface is implementation-independent;
;; the hash-table implementation (ht-env-*) is the default.
;;
;; Interface procedures (defined below as dispatchers):
;;   (env-empty)                -> env     ;; create fresh environment
;;   (env-lookup env name)      -> value   ;; error if not found
;;   (env-lookup-or-not-found env name) -> value or *env-not-found*
;;   (env-set env name val)     -> env     ;; bind in top scope
;;   (env-update! env name val) -> void    ;; mutate existing binding
;;   (env-get-box env name)     -> box     ;; mutable box for ref-cells
;;   (env-push-scope env)       -> env     ;; push new scope
;;   (env-scope-marker env)     -> env     ;; push scope, return marker
;;   (env-pop-to-marker env marker) -> env ;; pop to saved marker
;;
;; Phase 2 will add an alist-based implementation (from env.scm)
;; so that the elaborator can call eval-expr with its own
;; environment model.  The dispatch uses ht-env? to distinguish.

;;
;; Load mscheme hash table for O(1) variable lookup cache.
;;
(load "/Users/mika/cm3/cm3/m3-scheme/scheme-lib/src/hashtable.scm")

;; --- Hash-table environment type predicate ---
;; Hash-table env: a list of hash-table procedures (scope stack).
;; Distinguished from alist envs (vectors tagged 'env) by being a pair.
(define (ht-env? env)
  (and (pair? env) (not (vector? env))))

;; --- Hash-table implementation ---

(define (ht-env-empty) (list (make-string-hash-table 64)))

;; ====================================================================
;; 3a. Representation type registry (for rep/abstract/decode)
;; ====================================================================
;;
;; Maps type-name -> alist of (enum-name . encoding-value).
;; Populated from parsed S-expressions before running the interpreter.
;; Example: ("state_enc" . (("idle" . 0) ("fetch" . 1) ...))

(define *repr-registry* '())

(define (repr-register! type-name encodings)
  ;; encodings: alist of (name . value) pairs
  (set! *repr-registry* (cons (cons type-name encodings) *repr-registry*)))

(define (repr-lookup type-name)
  ;; Returns alist of (name . value) or #f
  (let ((entry (assoc type-name *repr-registry*)))
    (if entry (cdr entry) #f)))

;; Scan an S-expression tree for represents-type declarations and
;; register each in *repr-registry*.
(define (register-repr-types-from-sexp! sexp)
  (cond
   ((not (pair? sexp)) #f)
   ((and (eq? (car sexp) 'type-def)
         (pair? (cddr sexp))
         (pair? (caddr sexp))
         (eq? (car (caddr sexp)) 'represents-type))
    (let* ((type-name (cadr sexp))
           (repr-type (caddr sexp))
           (encodings (cddr repr-type)))
      (for-each
       (lambda (enc)
         (if (and (pair? enc) (eq? (car enc) 'encoding-explicit))
             (let ((table (map (lambda (pair)
                                 (cons (car pair) (cadr pair)))
                               (cdr enc))))
               (repr-register! type-name table))))
       encodings)))
   (else
    (for-each
     (lambda (child)
       (if (pair? child) (register-repr-types-from-sexp! child)))
     sexp))))

;; ====================================================================
;; 3b. Foreign procedure registry (for external procedure FFI)
;; ====================================================================
;;
;; Maps procedure name → (lang . binding) where:
;;   lang = "m3" | "scheme" | "c"
;;   binding = string (e.g., "MipsMemory.Read" or "hamming-r")
;;
;; Populated from external procedure declarations in the design.
;; For "scheme" bindings, the binding names a Scheme procedure.
;; For "m3" bindings, the binding is a qualified M3 name (Intf.Proc)
;; that must be registered via SchemeStubs in the binary.

(define *foreign-registry* '())

(define (register-foreign! name lang binding)
  (set! *foreign-registry*
        (cons (cons name (cons lang binding)) *foreign-registry*)))

(define (foreign-lookup name)
  ;; Returns (lang . binding) or #f
  (let ((entry (assoc name *foreign-registry*)))
    (if entry (cdr entry) #f)))

;; Scan an S-expression tree for external procedure declarations
;; and register each in *foreign-registry*.
;; Parser emits: (proc-external "name" (formals ...) ret-type (binding "lang" "proc"))
;; or:           (func-external "name" (formals ...) ret-type)
;; with optional binding clause.
(define (register-foreign-from-sexp! sexp)
  (cond
   ((not (pair? sexp)) #f)
   ((memq (car sexp) '(proc-external func-external))
    (let* ((name (cadr sexp))
           ;; Look for a binding clause in the remaining elements
           (rest (cddr sexp))
           (binding-clause
            (let scan ((items rest))
              (cond
               ((null? items) #f)
               ((and (pair? (car items)) (eq? (car (car items)) 'binding))
                (car items))
               (else (scan (cdr items)))))))
      (if binding-clause
          ;; (binding "lang" parts...)
          ;; Parser may split "proc-name" into ("" proc-name "")
          ;; Concatenate all elements after lang into the binding name.
          (let* ((lang (cadr binding-clause))
                 (rest (cddr binding-clause))
                 (proc (let loop ((items rest) (acc ""))
                         (if (null? items) acc
                             (let ((s (car items)))
                               (loop (cdr items)
                                     (string-append acc
                                       (cond
                                        ((string? s) s)
                                        ((symbol? s) (symbol->string s))
                                        (else "")))))))))
            (if (> (string-length proc) 0)
                (register-foreign! name lang proc))))))
   (else
    (for-each
     (lambda (child)
       (if (pair? child) (register-foreign-from-sexp! child)))
     sexp))))

;; Invoke a foreign procedure. Evaluates arguments in the current env,
;; then dispatches based on language binding.
(define (call-foreign name binding raw-args env channels)
  (let ((lang (car binding))
        (proc-name (cdr binding))
        (evaled-args (map (lambda (a) (eval-expr a env channels)) raw-args)))
    (cond
     ;; Scheme binding: look up a Scheme procedure and call it
     ((or (string=? lang "scheme") (string=? lang "scm"))
      (let ((proc (eval (string->symbol proc-name))))
        (apply proc evaled-args)))
     ;; M3 binding: call through mscheme's qualified name lookup
     ;; The procedure must be registered via SchemeStubs.
     ;; In mscheme, qualified calls are: (ModuleName.ProcName arg1 arg2 ...)
     ((string=? lang "m3")
      (let ((sym (string->symbol proc-name)))
        (let ((proc (eval sym)))
          (if proc
              (apply proc evaled-args)
              (error (string-append
                      "FFI: M3 procedure '" proc-name
                      "' not found. Was SchemeStubs generated?"))))))
     (else
      (error (string-append "FFI: unsupported language '" lang
                            "' for procedure '" name "'"))))))

;; Try foreign registry for unresolved procedure calls.
;; Called from eval-expr and interp-stmt call dispatch as the last
;; resort before "Undefined procedure" error.
(define (call-or-foreign proc-name raw-args env channels)
  (let ((ffi (foreign-lookup proc-name)))
    (if ffi
        (call-foreign proc-name ffi raw-args env channels)
        (error (string-append "Undefined procedure: " proc-name)))))

;; ====================================================================
;; Hash-table-based environment: stack of scopes
;; ====================================================================
;; env = list of hash tables, most recent (top) first.
;; Each hash table maps string -> mutable-box (a 1-element vector).
;; Box indirection enables ref-cells (VAR params) to share storage.

;; Ref-cell: wrapper around a caller's mutable box.
;; Reading dereferences the box; writing mutates the box.
(define (make-ref-cell box)
  (list 'ref-cell box))

(define (ref-cell? v)
  (and (pair? v) (eq? (car v) 'ref-cell)))

(define (ref-cell-read rc)
  ;; Chase ref-cell chain until we reach a plain value.
  (let ((v (vector-ref (cadr rc) 0)))
    (if (ref-cell? v) (ref-cell-read v) v)))

(define (ref-cell-write! rc val)
  ;; Chase ref-cell chain: if the target box contains another ref-cell,
  ;; write through recursively until we hit a plain value box.
  (let ((box (cadr rc)))
    (let ((current (vector-ref box 0)))
      (if (ref-cell? current)
          (ref-cell-write! current val)
          (vector-set! box 0 val)))))

;; ---- Array-slice view ----
;; A view into a contiguous sub-range of a vec-array.
;; (array-slice-view source-vec-array offset length)
;; Reads and writes are forwarded to the source array with offset applied.
(define (make-array-slice-view arr offset length)
  (list 'array-slice-view arr offset length))

(define (array-slice-view? v)
  (and (pair? v) (eq? (car v) 'array-slice-view)))

(define (array-slice-view-source v) (cadr v))
(define (array-slice-view-offset v) (caddr v))
(define (array-slice-view-length v) (cadddr v))

(define (array-slice-view-ref v idx)
  (let ((src (array-slice-view-source v))
        (off (array-slice-view-offset v)))
    (if (vec-array? src)
        (vec-array-ref src (+ off idx))
        (error "array-slice-view-ref: source is not a vec-array"))))

(define (array-slice-view-set! v idx val)
  (let ((src (array-slice-view-source v))
        (off (array-slice-view-offset v)))
    (if (vec-array? src)
        (vec-array-set! src (+ off idx) val)
        (error "array-slice-view-set!: source is not a vec-array"))))

;; number(arr) — return the element count of an array or slice view.
(define (interp-number-of val)
  (cond
    ((vec-array? val) (vector-length (caddr val)))
    ((array-slice-view? val) (array-slice-view-length val))
    ((and (pair? val) (list? val)) (length val))
    (else (error "number(): argument is not an array"))))

(define (ht-env-lookup env name)
  ;; Walk hash-table scope stack, return dereferenced value.
  (let scope-loop ((scopes env))
    (if (null? scopes)
        (error (string-append "Undefined variable: " name))
        (let ((found ((car scopes) 'retrieve name)))
          (if (eq? found '*hash-table-search-failed*)
              (scope-loop (cdr scopes))
              ;; found is a mutable box (vector)
              (let ((v (vector-ref found 0)))
                (if (ref-cell? v) (ref-cell-read v) v)))))))

(define *env-not-found* (list 'env-not-found))

(define (ht-env-lookup-or-not-found env name)
  ;; Like ht-env-lookup but returns *env-not-found* sentinel if not found.
  (let scope-loop ((scopes env))
    (if (null? scopes) *env-not-found*
        (let ((found ((car scopes) 'retrieve name)))
          (if (eq? found '*hash-table-search-failed*)
              (scope-loop (cdr scopes))
              (let ((v (vector-ref found 0)))
                (if (ref-cell? v) (ref-cell-read v) v)))))))

(define (ht-env-set env name val)
  ;; Insert or replace binding in top scope hash table.
  ;; Must use update-entry! (not add-entry!) to avoid unbounded growth
  ;; in loops: each assignment would add a duplicate entry, and lookups
  ;; degrade as the chain grows.
  ((car env) 'update-entry! name (vector val))
  env)

(define (ht-env-update! env name val)
  ;; Find binding in hash-table scope stack, mutate in place.
  ;; If the binding is a ref-cell, write through to the caller's box.
  (let scope-loop ((scopes env))
    (if (null? scopes)
        (error (string-append "Undefined variable for update: " name))
        (let ((found ((car scopes) 'retrieve name)))
          (if (eq? found '*hash-table-search-failed*)
              (scope-loop (cdr scopes))
              ;; found is a mutable box
              (let ((v (vector-ref found 0)))
                (if (ref-cell? v)
                    (ref-cell-write! v val)
                    (vector-set! found 0 val))))))))

;; Get the mutable box for a binding (used for creating ref-cells).
;; Hash-table env only — alist envs do not support ref-cells.
(define (ht-env-get-box env name)
  (let scope-loop ((scopes env))
    (if (null? scopes)
        (error (string-append "env-get-box: not found: " name))
        (let ((found ((car scopes) 'retrieve name)))
          (if (eq? found '*hash-table-search-failed*)
              (scope-loop (cdr scopes))
              found)))))

;; ====================================================================
;; Vector-backed arrays for O(1) access
;; ====================================================================
;; Arrays with known size <= *vec-array-max-size* use Scheme vectors.
;; Representation: (vec-array default-value vector)

(define *vec-array-max-size* 70000)

(define (make-vec-array size default)
  (list 'vec-array default (make-vector size default)))

(define (vec-array? v)
  (and (pair? v) (eq? (car v) 'vec-array)))

(define (vec-array-ref arr idx)
  (let ((vec (caddr arr)))
    (if (< idx (vector-length vec))
        (vector-ref vec idx)
        (cadr arr))))

(define (vec-array-set! arr idx val)
  (let ((vec (caddr arr)))
    (if (< idx (vector-length vec))
        (vector-set! vec idx val)
        (error (string-append "vec-array-set!: index "
                              (number->string idx) " out of range")))))

(define (vec-array-load-list! arr lst)
  (let loop ((rest lst) (i 0))
    (if (not (null? rest))
        (begin (vec-array-set! arr i (car rest))
               (loop (cdr rest) (+ i 1))))))

;; ---- Sparse arrays: alist-backed fallback for dynamic arrays ----
;; Representation: (sparse-array default-value entries-alist)
;; Used when array size is unknown or exceeds *vec-array-max-size*.

(define (make-sparse-array default)
  (list 'sparse-array default '()))

(define (sparse-array? v)
  (and (pair? v)
       (or (eq? (car v) 'sparse-array)
           (eq? (car v) 'vec-array))))

(define (sparse-array-ref arr idx)
  (if (vec-array? arr)
      (vec-array-ref arr idx)
      ;; alist fallback
      (let loop ((entries (caddr arr)))
        (if (null? entries) (cadr arr)
            (if (= (caar entries) idx) (cdar entries)
                (loop (cdr entries)))))))

(define (sparse-array-set! arr idx val)
  (if (vec-array? arr)
      (vec-array-set! arr idx val)
      ;; alist fallback
      (let loop ((entries (caddr arr)))
        (if (null? entries)
            (set-car! (cddr arr) (cons (cons idx val) (caddr arr)))
            (if (= (caar entries) idx)
                (set-cdr! (car entries) val)
                (loop (cdr entries)))))))

(define (sparse-array-load-list! arr lst)
  (let loop ((i 0) (rest lst))
    (if (null? rest) i
        (begin (sparse-array-set! arr i (car rest))
               (loop (+ i 1) (cdr rest))))))

;; ---- Hex file reader (for readHexInts built-in) ----

(define (interp-read-line port)
  (let loop ((acc '()))
    (let ((c (read-char port)))
      (cond
        ((eof-object? c)
         (if (null? acc) #f (list->string (reverse acc))))
        ((or (char=? c (integer->char 10)) (char=? c (integer->char 13)))
         (list->string (reverse acc)))
        (else (loop (cons c acc)))))))

(define (interp-hex-digit c)
  (cond
    ((and (char>=? c #\0) (char<=? c #\9))
     (- (char->integer c) (char->integer #\0)))
    ((and (char>=? c #\a) (char<=? c #\f))
     (+ 10 (- (char->integer c) (char->integer #\a))))
    ((and (char>=? c #\A) (char<=? c #\F))
     (+ 10 (- (char->integer c) (char->integer #\A))))
    (else #f)))

(define (interp-hex-string->number s)
  (let loop ((chars (string->list s)) (acc 0))
    (if (null? chars) acc
        (let ((d (interp-hex-digit (car chars))))
          (if d (loop (cdr chars) (+ (* acc 16) d))
              acc)))))

(define (interp-skip-ws cs)
  (cond
    ((null? cs) '())
    ((or (char=? (car cs) #\space)
         (char=? (car cs) (integer->char 9)))
     (interp-skip-ws (cdr cs)))
    (else cs)))

(define (interp-string-trim s)
  (let ((chars (string->list s)))
    (list->string (reverse (interp-skip-ws (reverse (interp-skip-ws chars)))))))

(define (interp-read-hex-file filename max-n arr)
  (let ((count 0))
    (call-with-input-file filename
      (lambda (port)
        (let loop ()
          (if (>= count max-n) count
              (let ((line (interp-read-line port)))
                (if (not line) count
                    (let ((trimmed (interp-string-trim line)))
                      (cond
                        ((= (string-length trimmed) 0) (loop))
                        ((and (>= (string-length trimmed) 2)
                              (char=? (string-ref trimmed 0) #\/)
                              (char=? (string-ref trimmed 1) #\/))
                         (loop))
                        (else
                         (vec-array-set! arr count
                                         (interp-hex-string->number trimmed))
                         (set! count (+ count 1))
                         (loop))))))))))))

;; Simple random number generator (mscheme may not have random)
;; Uses a linear congruential generator. Seeded from wall-clock time
;; if Time.Now is available, otherwise from a fixed seed.
(define *rng-state* 12345)
(define (random n)
  (set! *rng-state*
        (remainder (+ (* *rng-state* 1103515245) 12345) 2147483648))
  (remainder (quotient *rng-state* 65536) (max n 1)))
;; Seed RNG to vary across runs. Each fresh load of interp.scm
;; advances the LCG a semi-random number of steps based on the
;; load-time value of *rng-state* (which persists if interp.scm
;; is loaded multiple times in the same session).
;; For fresh mscheme sessions, the initial seed 12345 produces
;; deterministic but non-trivial nondeterministic choices.
;; The shuffle itself provides per-selection variation.

;; String escape sequences: \n → newline, \t → tab, \\ → backslash, \" → quote
(define (unescape-string s)
  (let ((chars (string->list s))
        (result '()))
    (let loop ((cs chars) (acc '()))
      (cond
        ((null? cs) (list->string (reverse acc)))
        ((and (char=? (car cs) #\\) (pair? (cdr cs)))
         (let ((next (cadr cs)))
           (cond
             ((char=? next #\n) (loop (cddr cs) (cons #\newline acc)))
             ((char=? next #\t) (loop (cddr cs) (cons #\tab acc)))
             ((char=? next #\\) (loop (cddr cs) (cons #\\ acc)))
             ((char=? next #\") (loop (cddr cs) (cons #\" acc)))
             (else (loop (cddr cs) (cons next (cons #\\ acc)))))))
        (else (loop (cdr cs) (cons (car cs) acc)))))))

;; find: return first element matching predicate (mscheme compat)
(define (find pred lst)
  (cond
    ((null? lst) #f)
    ((pred (car lst)) (car lst))
    (else (find pred (cdr lst)))))

;; Scope management (hash-table implementation):
;; Push a new hash table, pop back to a saved depth.
;; ht-env-scope-marker returns the scope stack itself (its identity).
;; ht-env-pop-to-marker restores the stack by returning the saved reference.
;; Between marker and pop, ht-env-set adds bindings to scopes pushed after the marker.
;; Popping discards those scopes entirely.

(define (ht-env-push-scope env)
  ;; Push a new empty hash table scope onto the stack.
  (cons (make-string-hash-table 16) env))

(define (ht-env-scope-marker env)
  ;; Push a new scope and return it. The returned value IS both the
  ;; new scoped env AND the marker. Use it as env for the scoped block.
  ;; ht-env-pop-to-marker discards the pushed scope by returning (cdr marker).
  (cons (make-string-hash-table 16) env))

(define (ht-env-pop-to-marker env marker)
  ;; Discard the scope that was pushed when marker was created.
  (cdr marker))

;; --- Alist-based environment adapter (for env.scm environments) ---
;;
;; The elaborator uses alist environments (defined in env.scm).
;; Representation: #(env parent bindings imports)
;;   parent   : parent env or #f
;;   bindings : ((name . value) ...) alist
;;   imports  : ((local-name . interface-record) ...) alist
;;
;; These adapter functions implement the env interface for alist envs,
;; enabling eval-expr to work with elaboration environments.
;; Must be kept in sync with env.scm's representation.

(define (elab-env? env)
  (and (vector? env)
       (>= (vector-length env) 4)
       (eq? (vector-ref env 0) 'env)))

(define (elab-env-parent env)   (vector-ref env 1))
(define (elab-env-bindings env) (vector-ref env 2))

(define (elab-env-lookup env name)
  ;; Walk parent chain, error if not found.
  (if (not env)
      (error (string-append "Undefined variable: " name))
      (let ((found (assoc name (elab-env-bindings env))))
        (if found (cdr found)
            (elab-env-lookup (elab-env-parent env) name)))))

(define (elab-env-lookup-or-not-found env name)
  ;; Walk parent chain, return *env-not-found* sentinel if not found.
  (if (not env) *env-not-found*
      (let ((found (assoc name (elab-env-bindings env))))
        (if found (cdr found)
            (elab-env-lookup-or-not-found (elab-env-parent env) name)))))

(define (elab-env-set env name val)
  ;; Add or replace binding in innermost scope, return env.
  (let ((existing (assoc name (elab-env-bindings env))))
    (if existing
        (set-cdr! existing val)
        (vector-set! env 2 (cons (cons name val)
                                  (elab-env-bindings env)))))
  env)

(define (elab-env-update! env name val)
  ;; Find binding in chain, mutate in place.
  (if (not env)
      (error (string-append "Undefined variable for update: " name))
      (let ((found (assoc name (elab-env-bindings env))))
        (if found (set-cdr! found val)
            (elab-env-update! (elab-env-parent env) name val)))))

(define (elab-env-push-scope env)
  ;; Create child scope with empty bindings and imports.
  (vector 'env env '() '()))

(define (elab-env-scope-marker env)
  ;; Push new scope, return as marker (same as push-scope).
  (vector 'env env '() '()))

(define (elab-env-pop-to-marker env marker)
  ;; Restore parent scope — marker's parent is the pre-push env.
  (elab-env-parent marker))


;; --- Generic environment interface dispatchers ---
;;
;; These procedures dispatch to the hash-table implementation (ht-env-*)
;; or the alist implementation (elab-env-*) based on env type.
;;
;; All call sites (eval-expr, interp-stmt, etc.) use these generic
;; names.  The concrete implementation is selected at runtime.

(define (env-empty) (ht-env-empty))

(define (env-lookup env name)
  (cond
    ((ht-env? env) (ht-env-lookup env name))
    ((elab-env? env) (elab-env-lookup env name))
    (else (error "env-lookup: unknown env type"))))

(define (env-lookup-or-not-found env name)
  (cond
    ((ht-env? env) (ht-env-lookup-or-not-found env name))
    ((elab-env? env) (elab-env-lookup-or-not-found env name))
    (else (error "env-lookup-or-not-found: unknown env type"))))

(define (env-set env name val)
  (cond
    ((ht-env? env) (ht-env-set env name val))
    ((elab-env? env) (elab-env-set env name val))
    (else (error "env-set: unknown env type"))))

(define (env-update! env name val)
  (cond
    ((ht-env? env) (ht-env-update! env name val))
    ((elab-env? env) (elab-env-update! env name val))
    (else (error "env-update!: unknown env type"))))

(define (env-get-box env name)
  (if (ht-env? env)
      (ht-env-get-box env name)
      (error "env-get-box: only supported for hash-table environments")))

(define (env-push-scope env)
  (cond
    ((ht-env? env) (ht-env-push-scope env))
    ((elab-env? env) (elab-env-push-scope env))
    (else (error "env-push-scope: unknown env type"))))

(define (env-scope-marker env)
  (cond
    ((ht-env? env) (ht-env-scope-marker env))
    ((elab-env? env) (elab-env-scope-marker env))
    (else (error "env-scope-marker: unknown env type"))))

(define (env-pop-to-marker env marker)
  (cond
    ((ht-env? env) (ht-env-pop-to-marker env marker))
    ((elab-env? env) (elab-env-pop-to-marker env marker))
    (else (error "env-pop-to-marker: unknown env type"))))

;; ====================================================================
;; 3b. Procedure table (for forward declarations)
;; ====================================================================

;; Procedure table: alist of (name . (params body kind))
;; kind is 'proc | 'task; default 'proc.
;; Allows forward references — procedures looked up at call time.
;; - proc: no-true-guard selection inside body = abort
;; - task: no-true-guard selection inside body = wait (block)
(define *proc-table* '())

(define (proc-table-add! name params body)
  (set! *proc-table* (cons (list name params body 'proc) *proc-table*)))

(define (proc-table-add!/kind name params body kind)
  (set! *proc-table* (cons (list name params body kind) *proc-table*)))

(define (proc-table-lookup name)
  (let ((entry (assoc name *proc-table*)))
    (if entry (cdr entry) #f)))

(define (proc-table-lookup-kind name)
  (let ((entry (assoc name *proc-table*)))
    (if (and entry (>= (length entry) 4))
        (list-ref entry 3)
        'proc)))  ; default to proc

;; Current calling-context flag: 'proc means no-true-guard = abort,
;; 'task or 'chp means no-true-guard = wait/block.
(define *call-context* 'chp)

;; assq-from: find first sublist in stmt whose car matches sym, return it.
;; Used to extract (decls ...), (body ...), (formals ...) from compound forms.
(define (assq-from stmt sym)
  (let loop ((items (cdr stmt)))
    (cond
      ((null? items) '())
      ((and (pair? (car items)) (eq? (caar items) sym)) (car items))
      (else (loop (cdr items))))))

;; last-elem: return the last element of a list (used to get body out
;; of a multi-element form like (chp-proc-def name formals ret body))
(define (last-elem lst)
  (if (or (null? lst) (null? (cdr lst))) (car lst)
      (last-elem (cdr lst))))

;; find-tagged-child: find the first child (pair) of node whose car is tag.
;; Returns the child or #f if not found.
(define (find-tagged-child node tag)
  (let loop ((items (cdr node)))
    (cond
      ((null? items) #f)
      ((and (pair? (car items)) (eq? (caar items) tag)) (car items))
      (else (loop (cdr items))))))

;; ====================================================================
;; 3b. Record type registry — for pack/unpack support
;; ====================================================================

;; Maps record type name → list of (field-name . bit-width).
;; Populated when processing type-defs from parsed S-expressions.
(define *record-type-registry* '())

(define (record-type-registry-reset!)
  (set! *record-type-registry* '()))

(define (record-type-register! name fields-with-widths)
  ;; fields-with-widths: list of (field-name . bit-width)
  (set! *record-type-registry*
        (cons (cons name fields-with-widths) *record-type-registry*)))


(define (record-type-lookup name)
  (let ((entry (assoc name *record-type-registry*)))
    (if entry (cdr entry) #f)))

;; Extract bit-width from a type expression (best effort)
;; Type alias registry: maps type name → underlying type S-expression.
;; Populated by register-type-aliases-from-parsed! (called from run-mips.scm).
(define *type-alias-env* '())

(define (type-alias-register! name type-expr)
  (set! *type-alias-env* (cons (cons name type-expr) *type-alias-env*)))

(define (type-alias-lookup name)
  (let ((entry (assoc name *type-alias-env*)))
    (if entry (cdr entry) #f)))

;; Evaluate a type-width expression to an integer.
;; Handles: plain number, (/ ...), (* ...), (+ ...), (- ...),
;; (** ...), (id name) via constant lookup.
(define (type-width-eval expr)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) 32)
    ((eq? (car expr) 'id)
     (let ((v (interp-constant-lookup (symbol->string (cadr expr)))))
       (if (and (not (eq? v *env-not-found*)) (number? v)) v 32)))
    ((eq? (car expr) '/)
     (let ((a (type-width-eval (cadr expr)))
           (b (type-width-eval (caddr expr))))
       (if (= b 0) 32 (quotient a b))))
    ((eq? (car expr) '*)
     (* (type-width-eval (cadr expr)) (type-width-eval (caddr expr))))
    ((eq? (car expr) '+)
     (+ (type-width-eval (cadr expr)) (type-width-eval (caddr expr))))
    ((eq? (car expr) '-)
     (- (type-width-eval (cadr expr)) (type-width-eval (caddr expr))))
    ((eq? (car expr) '**)
     (expt (type-width-eval (cadr expr)) (type-width-eval (caddr expr))))
    (else 32)))

(define (type-expr-bit-width ty)
  (cond
    ((not (pair? ty)) 32)  ; default guess
    ;; New format: (integer #f signed? W (lo hi)) or (integer #f signed? W ())
    ((eq? (car ty) 'integer)
     (let ((w (cadddr ty))
           (ranges (car (cddddr ty))))
       (cond
         ((number? w) w)
         ((and (pair? ranges) (number? (cadr ranges)))
          ;; nat/int with lo..hi — width = bits needed for hi
          (let ((hi (cadr ranges)))
            (let bw ((n hi) (w 0))
              (if (<= n 0) (max w 1) (bw (arithmetic-shift n -1) (+ w 1))))))
         (else 32))))
    ;; New format: (boolean #f)
    ((eq? (car ty) 'boolean) 1)
    ((eq? (car ty) 'named-type)
     (type-expr-bit-width-named (cadr ty)))
    ((eq? (car ty) 'id)
     (type-expr-bit-width-named (symbol->string (cadr ty))))
    (else 32)))

(define (type-expr-bit-width-named name)
  ;; Look up in record registry first
  (let ((layout (record-type-lookup name)))
    (if layout
        (let sum ((fs layout) (total 0))
          (if (null? fs) total
              (sum (cdr fs) (+ total (cdr (car fs))))))
        ;; Try type alias registry
        (let ((alias (type-alias-lookup name)))
          (if alias
              (type-expr-bit-width alias)
              ;; Try interpreter constant table (for const-evaluated widths)
              (let ((cval (interp-constant-lookup name)))
                (if (and (not (eq? cval *env-not-found*)) (number? cval))
                    cval
                    32)))))))

;; Register a record type from a parsed (record-type (field ...) ...) node
(define (register-record-from-type-def name type-expr)
  (if (and (pair? type-expr) (eq? (car type-expr) 'record-type))
      (let ((fields (cdr type-expr))
            (sname (if (symbol? name) (symbol->string name) name)))
        (let loop ((fs fields) (result '()))
          (if (null? fs)
              (record-type-register! sname (reverse result))
              (let ((f (car fs)))
                (if (and (pair? f) (eq? (car f) 'field)
                         (> (length f) 2))
                    (let ((fname (let ((n (cadr f)))
                                  (if (symbol? n) (symbol->string n) n)))
                          (ftype (caddr f)))
                      (loop (cdr fs)
                            (cons (cons fname (type-expr-bit-width ftype))
                                  result)))
                    (loop (cdr fs) result))))))))

;; Unpack bits into a record alist, given the record layout.
;; Packing is MSB-first: first field occupies the highest bits.
(define (unpack-bits layout bits-val)
  ;; Compute total width
  ;; NOTE: use (cdr (car x)) instead of (cdar x) — mscheme bug with cdar
  (let* ((total-width
          (let sum ((fs layout) (w 0))
            (if (null? fs) w (sum (cdr fs) (+ w (cdr (car fs))))))))
    ;; Extract fields MSB-first
    (let extract ((fs layout) (shift (- total-width (cdr (car layout)))) (result '()))
      (if (null? fs)
          (reverse result)
          (let* ((fname (car (car fs)))
                 (fwidth (cdr (car fs)))
                 (mask (- (arithmetic-shift 1 fwidth) 1))
                 (val (bitwise-and (arithmetic-shift bits-val (- shift)) mask))
                 (next-fs (cdr fs))
                 (next-shift (if (null? next-fs) 0
                                 (- shift (cdr (car next-fs))))))
            (extract next-fs next-shift
                     (cons (cons fname val) result)))))))

;; Pack a record alist into bits, given the record layout.
;; Packing is MSB-first: first field occupies the highest bits.
(define (pack-record layout rec-alist)
  ;; NOTE: use (cdr (car x)) instead of (cdar x) — mscheme bug with cdar
  (let* ((total-width
          (let sum ((fs layout) (w 0))
            (if (null? fs) w (sum (cdr fs) (+ w (cdr (car fs))))))))
    (let pack-loop ((fs layout) (shift (- total-width (cdr (car layout)))) (result 0))
      (if (null? fs)
          result
          (let* ((fname (car (car fs)))
                 (fwidth (cdr (car fs)))
                 (mask (- (arithmetic-shift 1 fwidth) 1))
                 (entry (assoc fname rec-alist))
                 (val (if entry (bitwise-and (cdr entry) mask) 0))
                 (next-fs (cdr fs))
                 (next-shift (if (null? next-fs) 0
                                 (- shift (cdr (car next-fs))))))
            (pack-loop next-fs next-shift
                       (bitwise-ior result (arithmetic-shift val shift))))))))

;; Variable type environment: maps variable name → type-name (for records).
;; Used by unpack to determine the target record layout.
(define *var-type-env* '())

(define (var-type-set! name type-name)
  (set! *var-type-env* (cons (cons name type-name) *var-type-env*)))

(define (var-type-lookup name)
  (let ((entry (assoc name *var-type-env*)))
    (if entry (cdr entry) #f)))

;; Resolve an unpack-pending value given the target type expression.
;; If val is (unpack-pending bits-val) and ty is a record/named record type,
;; perform the actual field extraction.  Otherwise return val unchanged.
(define (resolve-unpack val ty)
  (if (and (pair? val) (eq? (car val) 'unpack-pending))
      (let ((bits-val (cadr val)))
        ;; Try to find record layout from the type
        (let* ((layout
               (cond
                 ((and (pair? ty) (eq? (car ty) 'record-type))
                  ;; Inline record type: build layout on the fly
                  (map (lambda (f)
                         (if (and (pair? f) (eq? (car f) 'field) (> (length f) 2))
                             (cons (cadr f) (type-expr-bit-width (caddr f)))
                             (cons "?" 32)))
                       (cdr ty)))
                 ((and (pair? ty) (eq? (car ty) 'named-type))
                  (record-type-lookup (cadr ty)))
                 ((and (pair? ty) (eq? (car ty) 'id))
                  (record-type-lookup (symbol->string (cadr ty))))
                 ((string? ty)
                  (record-type-lookup ty))
                 ((and (pair? ty) (eq? (car ty) 'qualified-type)
                       (> (length ty) 2))
                  (record-type-lookup (caddr ty)))
                 ((and (pair? ty) (eq? (car ty) 'member-access)
                       (pair? (cadr ty)) (eq? (car (cadr ty)) 'id))
                  ;; Module.TypeName — try the field name
                  (record-type-lookup (symbol->string (caddr ty))))
                 (else #f))))
          (if layout
              (unpack-bits layout bits-val)
              bits-val)))  ; no layout found, return raw bits
      val))

;; ====================================================================
;; 4. Type checking / assignment rules
;; ====================================================================

;; Type descriptor: new format
;;   (integer #f #f W (lo hi)) — nat[lo..hi]
;;   (integer #f #t W (lo hi)) — int[lo..hi]
;;   (integer #f #f W ())      — bits[W]
;;   (integer #f #t W ())      — sbits[W]
;;   (integer #f #f () ())     — nat-unbounded
;;   (integer #f #t () ())     — int-unbounded
;;   (boolean #f)              — bool

(define (type-check-assign ty val)
  ;; Returns the (possibly truncated) value, or raises error
  (cond
    ((not (pair? ty)) val)  ; unknown type, pass through
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty))
           (w (cadddr ty))
           (ranges (car (cddddr ty))))
       (cond
         ;; nat/int with range: checked
         ((pair? ranges)
          (let ((lo (car ranges)) (hi (cadr ranges)))
            (if (and (>= val lo) (<= val hi))
                val
                (error (string-append "Range error: " (value->string val)
                                      " not in " (if signed "int" "nat")
                                      "[" (number->string lo)
                                      ".." (number->string hi) "]")))))
         ;; bits[W] (unsigned, no ranges, numeric width): truncating
         ((and (number? w) (not signed))
          (let ((mask (- (expt 2 w) 1)))
            (bitwise-and val mask)))
         ;; sbits[W] (signed, no ranges, numeric width): truncating + sign extend
         ((and (number? w) signed)
          (let* ((mask (- (expt 2 w) 1))
                 (trunc (bitwise-and val mask))
                 (sign-bit (expt 2 (- w 1))))
            (if (>= trunc sign-bit)
                (- trunc (expt 2 w))
                trunc)))
         ;; unbounded: pass through
         (else val))))
    ((eq? (car ty) 'boolean)
     (if (or (eqv? val 0) (eqv? val 1)) val
         (if val 1 0)))
    (else val)))

;; Extract the type of a bit-not operand for width-aware complement.
;; Returns the type s-expression if determinable, or #f.
(define (bit-not-operand-type operand)
  (cond
    ;; Direct variable: look up its declared type
    ((and (pair? operand) (eq? (car operand) 'id))
     (var-type-lookup (symbol->string (cadr operand))))
    ;; Boolean literal
    ((boolean? operand)
     '(boolean #f))
    ;; Nested not: same type as inner operand
    ((and (pair? operand) (eq? (car operand) 'not))
     (bit-not-operand-type (cadr operand)))
    ;; Array access on a typed variable: look up array's element type
    ;; (not implemented — would need array type decomposition)
    (else #f)))

;; Extract a numeric width from a type-width expression.
;; Handles plain number N.
(define (type-width-value w)
  (cond
    ((number? w) w)
    (else 32)))  ;; fallback: 32 bits

;; ====================================================================
;; 4b. S-expression AST node accessors
;; ====================================================================
;; Every AST node is a tagged list: (tag field1 field2 ...)
;; These accessors abstract the positional access.
;;
;; RULE: Use these instead of bare car/cdr on structured objects.
;; Bare car/cdr is only for generic list traversal (iterating, cons).

;; ---- Generic tag: (TAG ...) ----
;; (node-tag x) = (car x) for any tagged S-expression node
(define (node-tag x) (car x))

;; ---- Identifier: (id SYMBOL) ----
;; (get-id-name x) = (cadr x) — returns the symbol
(define (get-id-name x) (cadr x))

;; ---- Binary expressions: (OP LHS RHS) ----
;; Covers: + - * / % ** == != < > <= >= & | ^ << >>
;; (get-binop-lhs x) = (cadr x)
;; (get-binop-rhs x) = (caddr x)
(define (get-binop-lhs x) (cadr x))
(define (get-binop-rhs x) (caddr x))

;; ---- Unary expressions: (OP ARG) ----
;; Covers: not bnot succ pred ord abstract
;; (get-unop-arg x) = (cadr x)
(define (get-unop-arg x) (cadr x))

;; ---- Apply: (apply CALLEE ARG1 ARG2 ...) ----
;; (get-apply-callee x) = (cadr x)
;; (get-apply-args x) = (cddr x)
(define (get-apply-callee x) (cadr x))
(define (get-apply-args x) (cddr x))

;; ---- Conditional: (cond-expr COND THEN ELSE) | (if-expr COND THEN ELSE) ----
;; (get-cond-expr-cond x) = (cadr x)
;; (get-cond-expr-then x) = (caddr x)
;; (get-cond-expr-else x) = (cadddr x)
(define (get-cond-expr-cond x) (cadr x))
(define (get-cond-expr-then x) (caddr x))
(define (get-cond-expr-else x) (cadddr x))

;; ---- Member access: (member-access BASE FIELD-SYMBOL) ----
;; (get-member-access-base x) = (cadr x)
;; (get-member-access-field x) = (caddr x)
(define (get-member-access-base x) (cadr x))
(define (get-member-access-field x) (caddr x))

;; ---- Qualified: (qualified "Module" "Name") ----
;; (get-qualified-module x) = (cadr x)
;; (get-qualified-name x) = (caddr x)
(define (get-qualified-module x) (cadr x))
(define (get-qualified-name x) (caddr x))

;; ---- Array access: (array-access BASE INDEX) ----
;; (get-array-access-base x) = (cadr x)
;; (get-array-access-index x) = (caddr x)
(define (get-array-access-base x) (cadr x))
(define (get-array-access-index x) (caddr x))

;; ---- Array slice: (array-slice BASE LO HI) ----
;; (get-array-slice-base x) = (cadr x)
;; (get-array-slice-lo x) = (caddr x)
;; (get-array-slice-hi x) = (cadddr x)
(define (get-array-slice-base x) (cadr x))
(define (get-array-slice-lo x) (caddr x))
(define (get-array-slice-hi x) (cadddr x))

;; ---- Bit range: (bits EXPR HI LO) ----
;; (get-bits-expr x) = (cadr x)
;; (get-bits-hi x) = (caddr x)
;; (get-bits-lo x) = (cadddr x)
(define (get-bits-expr x) (cadr x))
(define (get-bits-hi x) (caddr x))
(define (get-bits-lo x) (cadddr x))

;; ---- Reduce: (reduce-OP VAR COUNT BODY) ----
;; (get-reduce-var x) = (cadr x)
;; (get-reduce-count x) = (caddr x)
;; (get-reduce-body x) = (cadddr x)
(define (get-reduce-var x) (cadr x))
(define (get-reduce-count x) (caddr x))
(define (get-reduce-body x) (cadddr x))

;; ---- Probe: (probe PORT-EXPR) ----
;; (get-probe-port x) = (cadr x)
(define (get-probe-port x) (cadr x))

;; ---- Nondet: (nondet TYPE-EXPR) ----
;; (get-nondet-type x) = (cadr x)
(define (get-nondet-type x) (cadr x))

;; ---- Post-inc/dec: (post-inc LV), (post-dec LV) ----
;; (get-post-op-lvalue x) = (cadr x)
(define (get-post-op-lvalue x) (cadr x))

;; ---- Rep/decode/val: (rep EXPR TYPE), (decode EXPR TYPE), (val EXPR TYPE) ----
;; (get-typed-op-expr x) = (cadr x)
;; (get-typed-op-type x) = (caddr x)
(define (get-typed-op-expr x) (cadr x))
(define (get-typed-op-type x) (caddr x))

;; ---- Enum literal: (enum-lit VAL-NAME TYPE) ----
;; (get-enum-lit-name x) = (cadr x)
;; (get-enum-lit-type x) = (caddr x)
(define (get-enum-lit-name x) (cadr x))
(define (get-enum-lit-type x) (caddr x))

;; ---- Set-lit: (set-lit TYPE ELEMS...) ----
;; (get-set-lit-elems x) = (cddr x)
(define (get-set-lit-elems x) (cddr x))

;; ---- Record constructors ----
;; (get-record-constructor-items x) = (cddr x) for (record-constructor TYPE ITEMS...)
(define (get-record-constructor-items x) (cddr x))
;; (get-record-constructor-positional-type x) = (cadr x)
(define (get-record-constructor-positional-type x) (cadr x))
;; (get-field-init-name x) = (cadr x) for (field-init NAME EXPR)
(define (get-field-init-name x) (cadr x))
;; (get-field-init-expr x) = (caddr x)
(define (get-field-init-expr x) (caddr x))

;; ---- Method call: (method-call OBJ METHOD-NAME ARGS...) ----
;; (get-method-call-name x) = (caddr x)
;; (get-method-call-args x) = (cdddr x)
(define (get-method-call-name x) (caddr x))
(define (get-method-call-args x) (cdddr x))

;; ---- Call-qualified: (call-qualified "Module" "proc" ARGS...) ----
;; (get-call-qualified-module x) = (cadr x)
;; (get-call-qualified-proc x) = (caddr x)
;; (get-call-qualified-args x) = (cdddr x)
(define (get-call-qualified-module x) (cadr x))
(define (get-call-qualified-proc x) (caddr x))
(define (get-call-qualified-args x) (cdddr x))

;; ---- Array constructor: (array-constructor TYPE ELEMS...) ----
;; (get-array-constructor-elems x) = (cddr x)
(define (get-array-constructor-elems x) (cddr x))

;; ---- Integer type: (integer #f SIGNED? W (LO HI)) ----
;; (get-integer-type-signed ty) = (caddr ty)
;; (get-integer-type-width ty) = (cadddr ty)
;; (get-integer-type-ranges ty) = (car (cddddr ty))
(define (get-integer-type-signed ty) (caddr ty))
(define (get-integer-type-width ty) (cadddr ty))
(define (get-integer-type-ranges ty) (car (cddddr ty)))

;; ---- Named type: (named-type NAME) ----
;; (get-named-type-name ty) = (cadr ty)
(define (get-named-type-name ty) (cadr ty))

;; ---- Record type: (record-type FIELD...) ----
;; (get-record-type-fields ty) = (cdr ty)
(define (get-record-type-fields ty) (cdr ty))

;; ---- Field: (field NAME TYPE) ----
;; (get-field-name f) = (cadr f)
;; (get-field-type f) = (caddr f)
(define (get-field-name f) (cadr f))
(define (get-field-type f) (caddr f))

;; ---- Enum type: (enum-type "name1" "name2" ...) ----
;; (get-enum-type-values ty) = (cdr ty)
(define (get-enum-type-values ty) (cdr ty))

;; ---- Array type: (array-type IDX-TYPE ELEM-TYPE) ----
;; (get-array-type-index ty) = (cadr ty)
;; (get-array-type-elem ty) = (caddr ty)
(define (get-array-type-index ty) (cadr ty))
(define (get-array-type-elem ty) (caddr ty))

;; ---- Range pair: (LO HI) — sublist in integer type ----
;; (get-range-lo r) = (car r)
;; (get-range-hi r) = (cadr r)
(define (get-range-lo r) (car r))
(define (get-range-hi r) (cadr r))

;; ---- Range node: (range LO-EXPR HI-EXPR) — in repl-sel ----
;; (get-range-expr-lo r) = (cadr r)
;; (get-range-expr-hi r) = (caddr r)
(define (get-range-expr-lo r) (cadr r))
(define (get-range-expr-hi r) (caddr r))

;; ---- Assign: (assign LHS RHS) ----
;; (get-assign-lhs s) = (cadr s)
;; (get-assign-rhs s) = (caddr s)
(define (get-assign-lhs s) (cadr s))
(define (get-assign-rhs s) (caddr s))

;; ---- Send: (send PORT-EXPR VAL-EXPR) ----
;; (get-send-port s) = (cadr s)
;; (get-send-val s) = (caddr s)
(define (get-send-port s) (cadr s))
(define (get-send-val s) (caddr s))

;; ---- Recv: (recv PORT-EXPR VAR-EXPR) ----
;; (get-recv-port s) = (cadr s)
;; (get-recv-var s) = (caddr s)
(define (get-recv-port s) (cadr s))
(define (get-recv-var s) (caddr s))

;; ---- Var-decl: (var-decl NAME TYPE) ----
;; (get-var-decl-name s) = (cadr s)
;; (get-var-decl-type s) = (caddr s)
(define (get-var-decl-name s) (cadr s))
(define (get-var-decl-type s) (caddr s))

;; ---- Var-decl-init: (var-decl-init NAME TYPE INIT-EXPR) ----
;; (get-var-decl-init-expr s) = (cadddr s)
(define (get-var-decl-init-expr s) (cadddr s))

;; ---- Const-def: (const-def NAME EXPR) ----
;; (get-const-def-name s) = (cadr s)
;; (get-const-def-expr s) = (caddr s)
(define (get-const-def-name s) (cadr s))
(define (get-const-def-expr s) (caddr s))

;; ---- Loop: (loop BODY) | (do BODY) ----
;; (get-loop-body-stmt s) = (cadr s)
(define (get-loop-body-stmt s) (cadr s))

;; ---- Elab-loop: (elab-loop VAR COUNT BODY) ----
;; (get-elab-loop-var s) = (cadr s)
;; (get-elab-loop-count s) = (caddr s)
;; (get-elab-loop-body s) = (cadddr s)
(define (get-elab-loop-var s) (cadr s))
(define (get-elab-loop-count s) (caddr s))
(define (get-elab-loop-body s) (cadddr s))

;; ---- Counted-loop: (counted-loop VAR COUNT BODY...) ----
;; (get-counted-loop-stmts s) = (cdddr s)
(define (get-counted-loop-stmts s) (cdddr s))

;; ---- Guard: (guard EXPR BODY...) ----
;; (get-guard-expr g) = (cadr g)
;; (get-guard-body g) = (cddr g)
(define (get-guard-expr g) (cadr g))
(define (get-guard-body g) (cddr g))

;; ---- Reveal method: (reveal-proc-method NAME BODY) ----
;; (get-reveal-method-name s) = (cadr s)
;; (get-reveal-method-body s) = (caddr s)
(define (get-reveal-method-name s) (cadr s))
(define (get-reveal-method-body s) (caddr s))

;; ---- Proc-def: (chp-proc-def NAME ...) ----
;; (get-proc-def-name s) = (cadr s)
(define (get-proc-def-name s) (cadr s))

;; ---- Interpreter results ----
;; (done ENV TRACE), (sel-done ENV TRACE), (sel-none ENV TRACE):
;; (get-result-env r) = (cadr r)
;; (get-result-trace r) = (caddr r)
(define (get-result-env r) (cadr r))
(define (get-result-trace r) (caddr r))
;; (blocked ACTION ENV K):
;; (get-blocked-action r) = (cadr r)
;; (get-blocked-env r) = (caddr r)
;; (get-blocked-k r) = (cadddr r)
(define (get-blocked-action r) (cadr r))
(define (get-blocked-env r) (caddr r))
(define (get-blocked-k r) (cadddr r))
;; (error MSG):
;; (get-error-msg r) = (cadr r)
(define (get-error-msg r) (cadr r))

;; ---- Channel actions ----
;; (send PORT-NAME VAL) as action, (recv PORT-NAME) as action:
;; (get-action-port a) = (cadr a)
;; (get-send-action-val a) = (caddr a)
(define (get-action-port a) (cadr a))
(define (get-send-action-val a) (caddr a))

;; ---- Internal interpreter values ----
(define (const-binding? v) (and (pair? v) (eq? (car v) 'const-binding)))
;; (get-const-binding-val v) = (cadr v)
(define (get-const-binding-val v) (cadr v))
(define (some-val? v) (and (pair? v) (eq? (car v) 'some-val)))
;; (get-some-val-value v) = (cadr v)
(define (get-some-val-value v) (cadr v))
(define (unpack-pending? v) (and (pair? v) (eq? (car v) 'unpack-pending)))
;; (get-unpack-pending-bits v) = (cadr v)
(define (get-unpack-pending-bits v) (cadr v))
(define (pending-send? s) (and (pair? s) (eq? (car s) 'pending-send)))
(define (pending-recv? s) (and (pair? s) (eq? (car s) 'pending-recv)))
;; Channel action predicates: (send PORT VAL) and (recv PORT)
(define (send-action? a) (and (pair? a) (eq? (car a) 'send)))
(define (recv-action? a) (and (pair? a) (eq? (car a) 'recv)))
(define (input-queue? s) (and (pair? s) (eq? (car s) 'input-queue)))
;; (get-input-queue-data s) = (cadr s)
(define (get-input-queue-data s) (cadr s))
(define (open-array? v) (and (pair? v) (eq? (car v) 'open-array)))

;; ---- Parsed nodes ----
;; (get-type-def-name td) = (cadr td) for (type-def NAME TYPE)
(define (get-type-def-name td) (cadr td))
;; (get-type-def-type td) = (caddr td)
(define (get-type-def-type td) (caddr td))
;; (get-process-name p) = (cadr p) for (process NAME ...)
(define (get-process-name p) (cadr p))
;; (get-instance-name i) = (cadr i)
(define (get-instance-name i) (cadr i))
;; (get-source-intf-name si) = (cadr si) for (source-intf NAME)
(define (get-source-intf-name si) (cadr si))
;; (get-named-binding-port nb) = (cadr nb) for (named-binding PORT VAL)
(define (get-named-binding-port nb) (cadr nb))
;; (get-named-binding-val nb) = (caddr nb)
(define (get-named-binding-val nb) (caddr nb))
;; (get-binding-lang b) = (cadr b) for (binding LANG REST...)
(define (get-binding-lang b) (cadr b))
;; (get-binding-rest b) = (cddr b)
(define (get-binding-rest b) (cddr b))
;; (get-formal-name f) = (cadr f) for (formal NAME MODE TYPE [DEFAULT])
(define (get-formal-name f) (cadr f))
;; (get-formal-mode f) = (caddr f)
(define (get-formal-mode f) (caddr f))
;; (get-formal-default f) = (car (cddddr f))
(define (get-formal-default f) (car (cddddr f)))
;; (get-repl-guard-var rg) = (cadr rg) for (repl-*-guard VAR RANGE TEMPLATE)
(define (get-repl-guard-var rg) (cadr rg))
;; (get-repl-guard-range rg) = (caddr rg)
(define (get-repl-guard-range rg) (caddr rg))
;; (get-repl-guard-template rg) = (cadddr rg)
(define (get-repl-guard-template rg) (cadddr rg))
;; (get-func-def-name fd) = (cadr fd)
(define (get-func-def-name fd) (cadr fd))
;; (get-func-def-formals fd) = (caddr fd)
(define (get-func-def-formals fd) (caddr fd))
;; (get-func-def-body fd) = (car (cddddr fd))
(define (get-func-def-body fd) (car (cddddr fd)))
;; (get-const-def-name cd) = (cadr cd) for (const-def NAME EXPR)
(define (get-const-def-name cd) (cadr cd))
;; (get-const-def-expr cd) = (caddr cd)
(define (get-const-def-expr cd) (caddr cd))

;; ---- Interpreter result nodes ----
;; (done ENV TRACE), (blocked ACTION ENV K), (error MSG)
;; (get-result-env r) = (cadr r) — env from a 'done result
(define (get-result-env r) (cadr r))
;; (get-result-trace r) = (caddr r) — trace from a 'done result
(define (get-result-trace r) (caddr r))
;; (get-blocked-action r) = (cadr r)
(define (get-blocked-action r) (cadr r))
;; (get-blocked-env r) = (caddr r)
(define (get-blocked-env r) (caddr r))
;; (get-blocked-k r) = (cadddr r)
(define (get-blocked-k r) (cadddr r))
;; (get-error-msg r) = (cadr r)
(define (get-error-msg r) (cadr r))

;; ---- Action nodes: (send PORT VAL), (recv PORT) ----
;; (get-action-port a) = (cadr a)
(define (get-action-port a) (cadr a))
;; (get-send-action-val a) = (caddr a) for (send PORT VAL)
(define (get-send-action-val a) (caddr a))
;; (pending-send? pend) — true if pending op is a send
(define (pending-send? pend) (and (pair? pend) (eq? (node-tag pend) 'send)))
;; (pending-recv? pend) — true if pending op is a recv
(define (pending-recv? pend) (and (pair? pend) (eq? (node-tag pend) 'recv)))
;; (input-queue? st) — true if channel state is an input-queue
(define (input-queue? st) (and (pair? st) (eq? (node-tag st) 'input-queue)))
;; (get-input-queue-data st) = (cadr st) for (input-queue DATA)
(define (get-input-queue-data st) (cadr st))
;; (open-array? x) — true if x is (open-array ...)
(define (open-array? x) (and (pair? x) (eq? (node-tag x) 'open-array)))

;; ====================================================================
;; 5. Expression evaluator
;; ====================================================================

;;; ================================================================
;;; Ghost built-in functions (seq/set operations)
;;; Returns the result value, or #f if not a built-in.
;;; ================================================================

(define (ghost-builtin proc-name raw-args env channels)
  (cond
   ((string=? proc-name "append")
    (let ((s (eval-expr (car raw-args) env channels))
          (e (eval-expr (cadr raw-args) env channels)))
      (if (list? s) (append s (list e)) (list e))))
   ((string=? proc-name "len")
    (let ((s (eval-expr (car raw-args) env channels)))
      (if (list? s) (length s) 0)))
   ((string=? proc-name "concat")
    (let ((a (eval-expr (car raw-args) env channels))
          (b (eval-expr (cadr raw-args) env channels)))
      (if (and (list? a) (list? b)) (append a b) '())))
   ((string=? proc-name "set_insert")
    (let ((s (eval-expr (car raw-args) env channels))
          (e (eval-expr (cadr raw-args) env channels)))
      (if (and (list? s) (not (member e s)))
          (sort (cons e s) <)
          (if (list? s) s (list e)))))
   ((string=? proc-name "set_remove")
    (let ((s (eval-expr (car raw-args) env channels))
          (e (eval-expr (cadr raw-args) env channels)))
      (if (list? s)
          (filter (lambda (x) (not (equal? x e))) s)
          '())))
   ((string=? proc-name "member")
    (let ((e (eval-expr (car raw-args) env channels))
          (s (eval-expr (cadr raw-args) env channels)))
      (if (and (list? s) (member e s)) 1 0)))
   ((string=? proc-name "card")
    (let ((s (eval-expr (car raw-args) env channels)))
      (if (list? s) (length s) 0)))
   ((string=? proc-name "seq_empty") '())
   ((string=? proc-name "set_empty") '())
   ((string=? proc-name "map_empty") '())
   ((string=? proc-name "map_put")
    (let ((m (eval-expr (car raw-args) env channels))
          (k (eval-expr (cadr raw-args) env channels))
          (v (eval-expr (caddr raw-args) env channels)))
      (cons (cons k v)
            (if (list? m)
                (filter (lambda (p) (not (equal? (car p) k))) m)
                '()))))
   ((string=? proc-name "map_get")
    (let ((m (eval-expr (car raw-args) env channels))
          (k (eval-expr (cadr raw-args) env channels)))
      (if (list? m)
          (let ((found (assoc k m)))
            (if found (cdr found) 0))
          0)))
   ((string=? proc-name "unwrap")
    (let ((v (eval-expr (car raw-args) env channels)))
      (if (and (pair? v) (eq? (car v) 'some-val)) (cadr v) 0)))
   ((string=? proc-name "is_some")
    (let ((v (eval-expr (car raw-args) env channels)))
      (if (and (pair? v) (eq? (car v) 'some-val)) 1 0)))
   ((string=? proc-name "is_none")
    (let ((v (eval-expr (car raw-args) env channels)))
      (if (eq? v 'none-val) 1 0)))
   ((string=? proc-name "map_has")
    (let ((m (eval-expr (car raw-args) env channels))
          (k (eval-expr (cadr raw-args) env channels)))
      (if (and (list? m) (assoc k m)) 1 0)))
   ;; Type conversion builtins
   ((string=? proc-name "ord")
    ;; ord(x) — integer ordinal of an enum value.
    ;; Since enum values are already integers in the interpreter, return as-is.
    (eval-expr (car raw-args) env channels))
   ((string=? proc-name "val")
    ;; val(n, T) — convert integer n to enum type T.
    ;; Since enum values are integers in the interpreter, return as-is.
    (eval-expr (car raw-args) env channels))
   ((string=? proc-name "b2i")
    ;; b2i(x) — bool to int: true→1, false→0.
    ;; The parser emits Scheme booleans #t/#f, not numbers.
    (let ((v (eval-expr (car raw-args) env channels)))
      (cond ((eq? v #t) 1)
            ((eq? v #f) 0)
            ((number? v) (if (not (= v 0)) 1 0))
            (else 0))))
   ((string=? proc-name "i2b")
    ;; i2b(x) — int to bool: 0→false(0), nonzero→true(1).
    (let ((v (eval-expr (car raw-args) env channels)))
      (if (and (number? v) (not (= v 0))) 1 0)))
   ((string=? proc-name "first")
    ;; first(T) — first value of a type. Return 0.
    0)
   ((string=? proc-name "last")
    ;; last(T) — last value of a type. Without type info, return 0.
    0)
   ((string=? proc-name "succ")
    ;; succ(x) — successor value
    (+ (eval-expr (car raw-args) env channels) 1))
   ((string=? proc-name "pred")
    ;; pred(x) — predecessor value
    (- (eval-expr (car raw-args) env channels) 1))
   (else #f)))

(define (eval-expr expr env channels)
  (cond
    ;; Atoms
    ((number? expr) expr)
    ((boolean? expr) expr)
    ((string? expr) expr)

    ;; S-expression nodes
    ((not (pair? expr)) (error (string-append "Unknown expr: " (symbol->string expr))))

    ((eq? (car expr) 'id)
     (let ((name (symbol->string (cadr expr))))
       (let ((val (env-lookup-or-not-found env name)))
         (if (eq? val *env-not-found*)
             ;; Fall back to imported constants (O(1) hash table)
             (let ((cval (interp-constant-lookup name)))
               (if (eq? cval *env-not-found*)
                   (error (string-append "Undefined variable: " name))
                   cval))
             ;; Unwrap const-binding to get the value
             (if (and (pair? val) (eq? (car val) 'const-binding))
                 (cadr val)
                 val)))))

    ;; Parser tag alias: (ident "x") → same as (id x)
    ((eq? (car expr) 'ident)
     (eval-expr (list 'id (let ((n (cadr expr)))
                            (if (string? n) (string->symbol n) n)))
                env channels))

    ;; Parser tag: (bool-lit true/false/#t/#f)
    ((eq? (car expr) 'bool-lit)
     (let ((v (cadr expr)))
       (cond ((eq? v #t) #t) ((eq? v #f) #f)
             ((eq? v 'true) #t) ((eq? v 'false) #f)
             (else v))))

    ;; Parser tag: (field-access base "field") → (member-access base field)
    ((eq? (car expr) 'field-access)
     (eval-expr (list 'member-access (cadr expr) (caddr expr))
                env channels))

    ;; Parser tag aliases for bitwise operators
    ((eq? (car expr) 'bit-and)
     (bitwise-and (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) 'bit-or)
     (bitwise-ior (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) 'bit-xor)
     (bitwise-xor (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))

    ;; Arithmetic
    ((eq? (car expr) '+)
     (+ (eval-expr (cadr expr) env channels)
        (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) '-)
     ;; Unary (1 arg) or binary (2 args)
     (if (null? (cddr expr))
         (- (eval-expr (cadr expr) env channels))
         (- (eval-expr (cadr expr) env channels)
            (eval-expr (caddr expr) env channels))))
    ((eq? (car expr) '*)
     (* (eval-expr (cadr expr) env channels)
        (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) '/)
     (quotient (eval-expr (cadr expr) env channels)
               (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) '%)
     (remainder (eval-expr (cadr expr) env channels)
                (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) '**)
     (expt (eval-expr (cadr expr) env channels)
           (eval-expr (caddr expr) env channels)))

    ;; Comparison
    ((eq? (car expr) '==)
     (if (= (eval-expr (cadr expr) env channels)
            (eval-expr (caddr expr) env channels)) 1 0))
    ((eq? (car expr) '!=)
     (if (not (= (eval-expr (cadr expr) env channels)
                 (eval-expr (caddr expr) env channels))) 1 0))
    ((eq? (car expr) '<)
     (if (< (eval-expr (cadr expr) env channels)
            (eval-expr (caddr expr) env channels)) 1 0))
    ((eq? (car expr) '>)
     (if (> (eval-expr (cadr expr) env channels)
            (eval-expr (caddr expr) env channels)) 1 0))
    ((eq? (car expr) '<=)
     (if (<= (eval-expr (cadr expr) env channels)
             (eval-expr (caddr expr) env channels)) 1 0))
    ((eq? (car expr) '>=)
     (if (>= (eval-expr (cadr expr) env channels)
             (eval-expr (caddr expr) env channels)) 1 0))

    ;; Logical short-circuit (FCSP &&, ||)
    ;; The S-expression tags && and || may not be readable as Scheme
    ;; symbols in all dialects, so we compare by string representation.
    ;; (&& a b): if a is false (0), return 0 WITHOUT evaluating b.
    ;;           else evaluate and return b.
    ;; (|| a b): if a is true (non-0), return a WITHOUT evaluating b.
    ;;           else evaluate and return b.
    ((and (symbol? (car expr))
          (string=? (symbol->string (car expr)) "&&"))
     (let ((va (eval-expr (cadr expr) env channels)))
       (if (= va 0)
           0  ; short-circuit: a is false, b not evaluated
           (eval-expr (caddr expr) env channels))))
    ((and (symbol? (car expr))
          (string=? (symbol->string (car expr)) "||"))
     (let ((va (eval-expr (cadr expr) env channels)))
       (if (not (= va 0))
           va  ; short-circuit: a is true, b not evaluated
           (eval-expr (caddr expr) env channels))))

    ;; Bitwise (always evaluates both operands)
    ;; & is the new tag for bitwise and (also accept band for compat)
    ((or (eq? (car expr) '&) (eq? (car expr) 'band))
     (bitwise-and (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((or (eq? (car expr) '|) (eq? (car expr) 'bor))
     (bitwise-ior (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((or (eq? (car expr) '^) (eq? (car expr) 'xor) (eq? (car expr) 'bxor))
     (bitwise-xor (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) 'bnot)
     (bitwise-not (eval-expr (cadr expr) env channels)))
    ;; not: ~ operator.  Polymorphic:
    ;;   bool       → logical negation (0↔1)
    ;;   bits[W]    → bitwise complement within W bits
    ;;   sbits[W]   → bitwise complement within W bits (signed)
    ;;   nat[W]     → bitwise complement within W bits
    ;; Matches FCSP semantics (csp.tex §Unary ~).
    ;; Also handles logical not for boolean args.
    ((eq? (car expr) 'not)
     (let* ((operand (cadr expr))
            (v (eval-expr operand env channels))
            (ty (bit-not-operand-type operand)))
       (cond
         ;; Bool: logical negation
         ((and (pair? ty) (eq? (car ty) 'boolean))
          (if (= v 0) 1 0))
         ;; integer type with numeric width: flip W bits
         ((and (pair? ty) (eq? (car ty) 'integer)
               (number? (cadddr ty)))
          (let* ((w (cadddr ty))
                 (mask (- (expt 2 w) 1)))
            (bitwise-and (bitwise-not v) mask)))
         ;; integer type with ranges: compute width from hi bound
         ((and (pair? ty) (eq? (car ty) 'integer)
               (pair? (car (cddddr ty))))
          (let* ((ranges (car (cddddr ty)))
                 (hi (cadr ranges))
                 (w (if (= hi 0) 1
                        (let wloop ((k 1) (p 2))
                          (if (>= p (+ hi 1)) k (wloop (+ k 1) (* p 2))))))
                 (mask (- (expt 2 w) 1)))
            (bitwise-and (bitwise-not v) mask)))
         ;; Fallback: boolean negation (safe for bool-valued expressions
         ;; where the type is unknown)
         (else (if (= v 0) 1 0)))))
    ((eq? (car expr) '<<)
     (arithmetic-shift (eval-expr (cadr expr) env channels)
                       (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) '>>)
     (arithmetic-shift (eval-expr (cadr expr) env channels)
                       (- (eval-expr (caddr expr) env channels))))

    ;; Post-increment: read current value, store value+1, return original.
    ((eq? (car expr) 'post-inc)
     (let* ((lv (cadr expr))
            (name (if (and (pair? lv) (eq? (car lv) 'id))
                      (symbol->string (cadr lv))
                      (error "post-inc: lvalue must be an identifier")))
            (old-val (env-lookup env name)))
       (env-update! env name (+ old-val 1))
       old-val))

    ;; Post-decrement: read current value, store value-1, return original.
    ((eq? (car expr) 'post-dec)
     (let* ((lv (cadr expr))
            (name (if (and (pair? lv) (eq? (car lv) 'id))
                      (symbol->string (cadr lv))
                      (error "post-dec: lvalue must be an identifier")))
            (old-val (env-lookup env name)))
       (env-update! env name (- old-val 1))
       old-val))

    ;; recv-expr / peek-expr: receive and peek as expression values.
    ;; Per FCSP manual §receive-expression and §peek, these block on a
    ;; channel from within an expression context.  The CPS-style
    ;; interpreter evaluates expressions synchronously, so a blocking
    ;; channel operation in expression context needs to be hoisted to
    ;; the statement level before interpretation.  Callers should
    ;; desugar `(send P (recv-expr Q))` to `(seq (var-decl t) (recv Q t) (send P t))`.
    ;; For now, raise a clear error.
    ((eq? (car expr) 'recv-expr)
     (error "interp: recv-expr not supported in expression context; hoist to (recv port var) statement before interp"))
    ((eq? (car expr) 'peek-expr)
     (error "interp: peek-expr not supported in expression context; peek is a channel primitive without a direct interp model"))

    ;; Probe: #channel — true if communication would not block
    ((eq? (car expr) 'probe)
     (let* ((port-name (if (eq? (car (cadr expr)) 'id)
                           (symbol->string (cadr (cadr expr)))
                           (cadr expr)))
            (ch (channel-find channels port-name)))
       (if ch
           (let ((st (channel-state ch)))
             (cond
               ((eq? st 'empty) 0)       ; nothing pending
               ((and (pair? st) (eq? (car st) 'pending-send)) 1)
               ((and (pair? st) (eq? (car st) 'pending-recv)) 1)
               (else 0)))
           0)))

    ;; Nondeterministic value: (nondet type-expr)
    ;; For bounded types: pick random value in range.
    ;; For unbounded types: runtime error.
    ((eq? (car expr) 'nondet)
     (let ((ty (cadr expr)))
       (cond
         ;; integer type with ranges: nat or int
         ((and (pair? ty) (eq? (car ty) 'integer)
               (pair? (car (cddddr ty))))
          (let* ((ranges (car (cddddr ty)))
                 (lo (car ranges)) (hi (cadr ranges)))
            (+ lo (random (+ (- hi lo) 1)))))
         ;; integer type with width, no ranges: bits/sbits
         ((and (pair? ty) (eq? (car ty) 'integer)
               (number? (cadddr ty)) (null? (car (cddddr ty))))
          (let ((w (cadddr ty)))
            (random (expt 2 w))))
         ;; boolean
         ((and (pair? ty) (eq? (car ty) 'boolean))
          (random 2))
         (else
          (error "Cannot simulate nondeterministic choice on unbounded type")))))

    ;; Procedure/task call: (apply (id name) arg1 arg2 ...)
    ;; Parameter modes (M3/FCSP semantics):
    ;;   - (input):  pass by VALUE — callee gets a copy
    ;;   + (output): pass by REFERENCE — callee writes, caller sees result
    ;;   +- (VAR):   pass by REFERENCE — callee reads AND writes caller's var
    ;;
    ;; Implementation: for +/+- params, the callee's env entry is a
    ;; ref-cell pointing to the caller's env pair.  env-lookup and
    ;; env-update! dereference ref-cells transparently.
    ;; pack: record → bits (combine fields with shifts)
    ;; Uses the record type registry for field widths.
    ((eq? (car expr) 'pack)
     (let ((rec-val (eval-expr (cadr expr) env channels)))
       (if (and (pair? rec-val) (pair? (car rec-val))
                (string? (caar rec-val)))
           ;; rec-val is an alist — find matching layout
           (let* ((field-names (map car rec-val))
                  (layout (let search ((regs *record-type-registry*))
                            (if (null? regs) #f
                                (let ((reg-fields (map car (cdar regs))))
                                  (if (equal? reg-fields field-names)
                                      (cdar regs)
                                      (search (cdr regs))))))))
             (if layout
                 (pack-record layout rec-val)
                 ;; Fallback: 8-bit fields
                 (let pack-loop ((fields rec-val) (result 0) (shift 0))
                   (if (null? fields) result
                       (let ((val (cdar fields))
                             (width 8))
                         (pack-loop (cdr fields)
                                    (bitwise-ior (arithmetic-shift result width) val)
                                    (+ shift width)))))))
           rec-val)))

    ;; unpack: bits → record (extract fields with masks)
    ;; If the target variable has a record type, extract fields properly.
    ;; Otherwise returns the raw value for backward compatibility.
    ((eq? (car expr) 'unpack)
     (let ((bits-val (eval-expr (cadr expr) env channels)))
       ;; Try to find a record layout from context.
       ;; The caller (var-decl-init) will check the target type.
       ;; For now, tag the value so the assignment handler can detect it.
       (list 'unpack-pending bits-val)))

    ((eq? (car expr) 'none) 'none-val)

    ((eq? (car expr) 'some)
     (let ((v (eval-expr (cadr expr) env channels)))
       (list 'some-val v)))

    ;; Array constructor: (array-constructor (array-type idx-type elem-type) e1 e2 ...)
    ;; Evaluates each element and constructs a vec-array.
    ((eq? (car expr) 'array-constructor)
     (let* ((elems (cddr expr))
            (vals (map (lambda (e) (eval-expr e env channels)) elems))
            (n (length vals))
            (arr (make-vec-array n 0)))
       (let loop ((i 0) (vs vals))
         (if (null? vs) arr
             (begin (vec-array-set! arr i (car vs))
                    (loop (+ i 1) (cdr vs)))))))

    ((eq? (car expr) 'apply)
     (let* ((callee (cadr expr))
            (proc-name (if (and (pair? callee) (eq? (car callee) 'id))
                           (symbol->string (cadr callee))
                           (if (string? callee) callee
                               (error "apply: callee must be (id name)"))))
            (raw-args (cddr expr))
            (builtin (ghost-builtin proc-name raw-args env channels)))
       (if builtin
           builtin
       ;; Handle pack/unpack as built-in calls (parser emits them as call nodes)
       (if (string=? proc-name "unpack")
           (let ((bits-val (eval-expr (car raw-args) env channels)))
             (list 'unpack-pending bits-val))
       (if (string=? proc-name "pack")
           (let ((rec-val (eval-expr (car raw-args) env channels)))
             (if (and (pair? rec-val) (pair? (car rec-val))
                      (string? (caar rec-val)))
                 ;; Find matching layout from registry
                 (let* ((field-names (map car rec-val))
                        (layout (let search ((regs *record-type-registry*))
                                  (if (null? regs) #f
                                      (let ((reg-fields (map car (cdr (car regs)))))
                                        (if (equal? reg-fields field-names)
                                            (cdr (car regs))
                                            (search (cdr regs))))))))
                   (if layout
                       (pack-record layout rec-val)
                       ;; Fallback: MSB-first with 8-bit fields
                       (let pack-loop ((fs rec-val) (result 0))
                         (if (null? fs) result
                             (pack-loop (cdr fs)
                                        (bitwise-ior (arithmetic-shift result 8)
                                                     (cdr (car fs))))))))
                 rec-val))
       ;; Built-in simulation functions: simtime, time, walltime
       (if (or (string=? proc-name "simtime") (string=? proc-name "time"))
           *interp-sim-time*
       (if (string=? proc-name "walltime")
           ;; Wall-clock time. In plain mscheme returns 0.
           ;; In cast3c (with M3 Time module), would call Time.Now.
           0

       ;; Built-in functions: min, max, abs, log2 (manual §13.11)
       (if (string=? proc-name "min")
           (let ((a (eval-expr (car raw-args) env channels))
                 (b (eval-expr (cadr raw-args) env channels)))
             (if (< a b) a b))
       (if (string=? proc-name "max")
           (let ((a (eval-expr (car raw-args) env channels))
                 (b (eval-expr (cadr raw-args) env channels)))
             (if (> a b) a b))
       (if (string=? proc-name "abs")
           (let ((a (eval-expr (car raw-args) env channels)))
             (if (< a 0) (- a) a))
       (if (string=? proc-name "log2")
           (let ((a (eval-expr (car raw-args) env channels)))
             (cond
               ((<= a 0)
                (error (string-append "Runtime error: log2("
                        (number->string a)
                        ") — argument must be positive.")))
               ((= a 1) 0)
               (else
                ;; ceil(log2(a)) = bits to represent 0..a-1
                (let loop ((n 0) (v 1))
                  (if (>= v a) n
                      (loop (+ n 1) (* v 2)))))))
       ;; random(x): random x-bit value in [0, 2^x) (manual §13.11.1)
       (if (string=? proc-name "random")
           (let ((x (eval-expr (car raw-args) env channels)))
             (cond
               ((< x 0)
                (error (string-append "Runtime error: random("
                        (number->string x)
                        ") — argument must be non-negative.")))
               ((= x 0) 0)
               (else (random (arithmetic-shift 1 x)))))
       ;; readHexInts(filename, maxN, array): read hex file into array, return count
       (if (string=? proc-name "readHexInts")
           (let* ((raw-filename (eval-expr (car raw-args) env channels))
                  (filename (if (and (> (string-length raw-filename) 0)
                                     (not (char=? (string-ref raw-filename 0) #\/)))
                                (string-append *interp-source-dir* "/" raw-filename)
                                raw-filename))
                  (max-n (eval-expr (cadr raw-args) env channels))
                  (arr-arg (caddr raw-args))
                  (arr-name (cond
                              ((and (pair? arr-arg) (eq? (car arr-arg) 'id))
                               (symbol->string (cadr arr-arg)))
                              ((string? arr-arg) arr-arg)
                              (else (error "readHexInts: third argument must be an array variable"))))
                  (arr (env-lookup env arr-name)))
             (if (vec-array? arr)
                 (interp-read-hex-file filename max-n arr)
                 0))
       (let* ((proc-info (proc-table-lookup proc-name))
              (proc-kind (proc-table-lookup-kind proc-name)))
       (if proc-info
           (let* ((params (car proc-info))
                  (body (cadr proc-info))
                  (call-env (env-empty))
                  (saved-ctx *call-context*))
             ;; Bind parameters according to mode
             (let bind-loop ((ps params) (ra raw-args) (ce call-env))
               (if (null? ps)
                   ;; Execute body as a statement; procedure return value
                   ;; is the binding of proc-name in call-env (Pascal style).
                   ;; Pre-bind proc-name to 0 in call-env so the body can
                   ;; assign to it.  Set *call-context* so selections use
                   ;; the correct no-true-guard semantics (proc=abort).
                   (let ((ce2 (env-set ce proc-name 0)))
                     (set! *call-context* proc-kind)
                     (let ((result (interp-stmt body ce2 channels '())))
                       (set! *call-context* saved-ctx)
                       (cond
                         ((eq? (car result) 'done)
                          (env-lookup (cadr result) proc-name))
                         ((eq? (car result) 'error)
                          (error (cadr result)))
                         (else 0))))
                   (let* ((p (car ps))
                          ;; param format: (formal "name" mode type [default])
                          (pname (if (and (pair? p) (> (length p) 1))
                                     (cadr p) (if (pair? p) (car p) p)))
                          (pmode (if (and (pair? p) (> (length p) 2))
                                     (caddr p) '-))
                          (has-default (and (pair? p) (> (length p) 4)))
                          (default-expr (if has-default (car (cddddr p)) #f))
                          (arg-expr (if (null? ra) #f (car ra)))
                          (rest-ra (if (null? ra) '() (cdr ra))))
                     (cond
                       ;; - (input): pass by value — copy
                       ((eq? pmode '-)
                        (let ((val (cond
                                     (arg-expr (eval-expr arg-expr env channels))
                                     (default-expr (eval-expr default-expr env channels))
                                     (else 0))))
                          (bind-loop (cdr ps) rest-ra
                                     (env-set ce pname val))))
                       ;; + or +- (output/VAR): pass by reference
                       ;; Supports: (id name), (array-access base idx),
                       ;; (array-slice base lo hi), (member-access base field)
                       ((or (eq? pmode '+) (eq? pmode '+-))
                        (cond
                          ;; Simple variable: share caller's box
                          ((and arg-expr (pair? arg-expr)
                                (eq? (car arg-expr) 'id))
                           (let* ((caller-name (symbol->string (cadr arg-expr)))
                                  (caller-box (env-get-box env caller-name))
                                  (caller-val (vector-ref caller-box 0))
                                  (actual-val (if (ref-cell? caller-val)
                                                  (ref-cell-read caller-val)
                                                  caller-val)))
                             ;; For + mode, initialize to type default (0)
                             (if (eq? pmode '+)
                                 (cond
                                   ((vec-array? actual-val)
                                    ;; Zero the array for + mode
                                    (let ((vec (caddr actual-val))
                                          (def (cadr actual-val)))
                                      (let zloop ((i 0))
                                        (if (< i (vector-length vec))
                                            (begin (vector-set! vec i def)
                                                   (zloop (+ i 1)))))))
                                   (else
                                    ;; Scalar: initialize to 0
                                    (if (ref-cell? caller-val)
                                        (ref-cell-write! caller-val 0)
                                        (vector-set! caller-box 0 0)))))
                             (bind-loop (cdr ps) rest-ra
                                        (env-set ce pname
                                                 (make-ref-cell caller-box)))))
                          ;; Array element: (array-access (id name) idx)
                          ;; Share the caller's array but bind only the element
                          ((and arg-expr (pair? arg-expr)
                                (eq? (car arg-expr) 'array-access)
                                (pair? (cadr arg-expr))
                                (eq? (car (cadr arg-expr)) 'id))
                           (let* ((arr-name (symbol->string (cadr (cadr arg-expr))))
                                  (idx (eval-expr (caddr arg-expr) env channels))
                                  (arr (env-lookup env arr-name)))
                             (if (vec-array? arr)
                                 ;; Create a ref-cell that aliases the array element
                                 ;; We need an indirection: a box whose value is
                                 ;; read/written through the array
                                 (let ((elem-box (vector (vec-array-ref arr idx))))
                                   ;; For + mode, initialize to 0
                                   (if (eq? pmode '+)
                                       (begin (vec-array-set! arr idx 0)
                                              (vector-set! elem-box 0 0)))
                                   (bind-loop (cdr ps) rest-ra
                                              (env-set ce pname
                                                       (make-ref-cell elem-box))))
                                 ;; Fallback: evaluate and bind
                                 (bind-loop (cdr ps) rest-ra
                                            (env-set ce pname
                                                     (eval-expr arg-expr env channels))))))
                          ;; Array slice: (array-slice (id arr) lo hi)
                          ;; Creates a view into the caller's array
                          ((and arg-expr (pair? arg-expr)
                                (eq? (car arg-expr) 'array-slice))
                           (let ((slice-val (eval-expr arg-expr env channels)))
                             (bind-loop (cdr ps) rest-ra
                                        (env-set ce pname slice-val))))
                          ;; Field access: (member-access (id name) field)
                          ((and arg-expr (pair? arg-expr)
                                (eq? (car arg-expr) 'member-access)
                                (pair? (cadr arg-expr))
                                (eq? (car (cadr arg-expr)) 'id))
                           (let* ((rec-name (symbol->string (cadr (cadr arg-expr))))
                                  (field (symbol->string (caddr arg-expr)))
                                  (rec (env-lookup env rec-name))
                                  (entry (assoc field rec)))
                             (if entry
                                 (let ((field-box (vector (cdr entry))))
                                   (if (eq? pmode '+)
                                       (begin (set-cdr! entry 0)
                                              (vector-set! field-box 0 0)))
                                   (bind-loop (cdr ps) rest-ra
                                              (env-set ce pname
                                                       (make-ref-cell field-box))))
                                 (error (string-append
                                  "Runtime error: no field '" field
                                  "' in record '" rec-name "'")))))
                          ;; Non-designator: runtime error for +/+-
                          (else
                           (error (string-append
                            "Runtime error: actual for '"
                            (symbol->string pmode)
                            "' parameter '" pname
                            "' must be a variable, not an expression.")))))
                       ;; Unknown mode: treat as input
                       (else
                        (let ((val (cond
                                     (arg-expr (eval-expr arg-expr env channels))
                                     (default-expr (eval-expr default-expr env channels))
                                     (else 0))))
                          (bind-loop (cdr ps) rest-ra
                                     (env-set ce pname val)))))))))
           ;; Not in proc table — try foreign registry
           (call-or-foreign proc-name raw-args env channels))))))))))))))))

    ;; Method call as expression: (method-call obj method-name args ...)
    ;; Delegate to regular call mechanism (methods registered in proc-table)
    ((eq? (car expr) 'method-call)
     (let* ((method-name (caddr expr))
            (raw-args (cdddr expr)))
       (eval-expr `(apply (id ,(string->symbol method-name)) ,@raw-args) env channels)))

    ;; Qualified access: (qualified "Intf" "name")
    ((eq? (car expr) 'qualified)
     (let ((v (env-lookup env (string-append (cadr expr) "." (caddr expr)))))
       (if v v
           (error (string-append "Undefined: "
                                 (cadr expr) "." (caddr expr))))))

    ;; Ternary / conditional expression: (cond-expr cond then else)
    ;; Parser emits cond-expr; also accept if-expr for compatibility.
    ((or (eq? (car expr) 'cond-expr) (eq? (car expr) 'if-expr))
     (let ((cond-val (eval-expr (cadr expr) env channels)))
       (if (not (= cond-val 0))
           (eval-expr (caddr expr) env channels)
           (eval-expr (cadddr expr) env channels))))

    ;; Field access: (member-access expr field)
    ;; field is now a symbol in the new format
    ((eq? (car expr) 'member-access)
     (let ((base-expr (cadr expr))
           (field-sym (caddr expr))
           (field (if (symbol? (caddr expr))
                      (symbol->string (caddr expr))
                      (caddr expr))))
       ;; Check for qualified constant: Module.CONST
       (if (and (pair? base-expr) (eq? (car base-expr) 'id))
           (let* ((mod-name (symbol->string (cadr base-expr)))
                  (qual-name (string-append mod-name "." field))
                  (cval (interp-constant-lookup qual-name)))
             (if (not (eq? cval *env-not-found*)) cval
                 ;; Try unqualified
                 (let ((fval (interp-constant-lookup field)))
                   (if (not (eq? fval *env-not-found*)) fval
                       ;; Fall through to record field access
                       (let ((base (eval-expr base-expr env channels)))
                         (if (pair? base)
                             (let ((entry (assoc field base)))
                               (if entry (cdr entry)
                                   (error (string-append "No field '" field "' in record"))))
                             (error "Field access on non-record value")))))))
           ;; Base is not a simple id — evaluate as record field access
           (let ((base (eval-expr base-expr env channels)))
             (if (pair? base)
                 (let ((entry (assoc field base)))
                   (if entry (cdr entry)
                       (error (string-append "No field '" field "' in record"))))
                 (error "Field access on non-record value"))))))

    ;; Record constructor (named):
    ;; (record-constructor type-expr (field-init "name" expr) ...)
    ((eq? (car expr) 'record-constructor)
     (let loop ((items (cddr expr)) (result '()))
       (if (null? items)
           (reverse result)
           (let ((item (car items)))
             (if (and (pair? item) (eq? (car item) 'field-init))
                 (loop (cdr items)
                       (cons (cons (cadr item)
                                   (eval-expr (caddr item) env channels))
                             result))
                 (loop (cdr items) result))))))

    ;; Record constructor (positional):
    ;; (record-constructor-positional type-expr expr ...)
    ((eq? (car expr) 'record-constructor-positional)
     (let* ((type-ref (cadr expr))
            (type-name (cond ((string? type-ref) type-ref)
                             ((and (pair? type-ref) (eq? (car type-ref) 'id))
                              (symbol->string (cadr type-ref)))
                             (else #f)))
            (layout (and type-name (record-type-lookup type-name)))
            (vals (let vloop ((items (cddr expr)) (acc '()))
                    (if (null? items) (reverse acc)
                        (vloop (cdr items)
                               (cons (eval-expr (car items) env channels) acc))))))
       (if (not layout)
           (error (string-append "Record type not found: "
                                 (if type-name type-name "?"))))
       (if (not (= (length layout) (length vals)))
           (error "Wrong field count in positional constructor"))
       (let ploop ((fs layout) (vs vals) (acc '()))
         (if (null? fs) (reverse acc)
             (ploop (cdr fs) (cdr vs)
                    (cons (cons (car (car fs)) (car vs)) acc))))))

    ;; Array access: (array-access expr index-expr)
    ;; Supports vec-array (O(1)), array-slice-view, and plain list (O(n)).
    ((eq? (car expr) 'array-access)
     (let ((arr (eval-expr (cadr expr) env channels))
           (idx (eval-expr (caddr expr) env channels)))
       (cond
         ((vec-array? arr) (vec-array-ref arr idx))
         ((sparse-array? arr) (sparse-array-ref arr idx))
         ((array-slice-view? arr) (array-slice-view-ref arr idx))
         ((and (pair? arr) (list? arr))
          (if (< idx (length arr))
              (list-ref arr idx)
              (error (string-append "Array index out of bounds: "
                                    (number->string idx)))))
         (else (error "Array access on non-array value")))))

    ;; Array slice: (array-slice expr lo-expr hi-expr) → array-slice-view
    ;; Creates a view into the source array from index lo to hi (inclusive).
    ((eq? (car expr) 'array-slice)
     (let ((arr (eval-expr (cadr expr) env channels))
           (lo  (eval-expr (caddr expr) env channels))
           (hi  (eval-expr (cadddr expr) env channels)))
       (let ((len (+ (- hi lo) 1)))
         (cond
           ((vec-array? arr) (make-array-slice-view arr lo len))
           ((array-slice-view? arr)
            ;; Slice of a slice — compose offsets
            (make-array-slice-view (array-slice-view-source arr)
                                  (+ (array-slice-view-offset arr) lo)
                                  len))
           (else (error "array-slice on non-array value"))))))

    ;; number(expr): return element count of array/slice
    ((eq? (car expr) 'number)
     (let ((val (eval-expr (cadr expr) env channels)))
       (interp-number-of val)))

    ;; ================================================================
    ;; Enum support
    ;; ================================================================
    ;; Enum values are represented as integers 0..N-1.
    ;; The type carries the value names: (enum-type "idle" "running" "done")
    ;; An enum literal is (enum-lit "running" (enum-type "idle" "running" "done"))
    ;;   → evaluated to its ordinal (1 in this case).

    ((eq? (car expr) 'enum-lit)
     (let* ((val-name (cadr expr))
            (ty (caddr expr))
            (vals (cdr ty)))  ; list of enum value strings
       (let find ((vs vals) (i 0))
         (cond
           ((null? vs) (error (string-append "Enum value not found: " val-name)))
           ((string=? (car vs) val-name) i)
           (else (find (cdr vs) (+ i 1)))))))

    ;; first(T): returns the first value of a type
    ;; (first type-expr) → integer
    ((eq? (car expr) 'first)
     (let ((ty (cadr expr)))
       (cond
         ;; integer type with ranges: lo
         ((and (pair? ty) (eq? (car ty) 'integer)
               (pair? (car (cddddr ty))))
          (car (car (cddddr ty))))
         ;; bits[W] (unsigned, no ranges): 0
         ((and (pair? ty) (eq? (car ty) 'integer)
               (not (caddr ty)) (number? (cadddr ty))
               (null? (car (cddddr ty))))
          0)
         ;; sbits[W] (signed, no ranges): -2^(W-1)
         ((and (pair? ty) (eq? (car ty) 'integer)
               (caddr ty) (number? (cadddr ty))
               (null? (car (cddddr ty))))
          (- (expt 2 (- (cadddr ty) 1))))
         ((and (pair? ty) (eq? (car ty) 'boolean))  0)
         ((and (pair? ty) (eq? (car ty) 'enum-type))  0)
         ;; first on open-array or plain array identifier
         ((and (pair? ty) (eq? (car ty) 'open-array)) (cadr ty))
         ((and (pair? ty) (eq? (car ty) 'id))
          (let ((arr (eval-expr ty env channels)))
            (cond
              ((and (pair? arr) (eq? (car arr) 'open-array)) (cadr arr))
              ((pair? arr) 0)
              (else 0))))
         (else 0))))

    ;; last(T): returns the last value of a type
    ;; (last type-expr) → integer
    ((eq? (car expr) 'last)
     (let ((ty (cadr expr)))
       (cond
         ;; integer type with ranges: hi
         ((and (pair? ty) (eq? (car ty) 'integer)
               (pair? (car (cddddr ty))))
          (cadr (car (cddddr ty))))
         ;; bits[W] (unsigned, no ranges): 2^W-1
         ((and (pair? ty) (eq? (car ty) 'integer)
               (not (caddr ty)) (number? (cadddr ty))
               (null? (car (cddddr ty))))
          (- (expt 2 (cadddr ty)) 1))
         ;; sbits[W] (signed, no ranges): 2^(W-1)-1
         ((and (pair? ty) (eq? (car ty) 'integer)
               (caddr ty) (number? (cadddr ty))
               (null? (car (cddddr ty))))
          (- (expt 2 (- (cadddr ty) 1)) 1))
         ((and (pair? ty) (eq? (car ty) 'boolean))  1)
         ((and (pair? ty) (eq? (car ty) 'enum-type))
          (- (length (cdr ty)) 1))
         ;; last on open-array or plain array identifier
         ((and (pair? ty) (eq? (car ty) 'open-array)) (caddr ty))
         ((and (pair? ty) (eq? (car ty) 'id))
          (let ((arr (eval-expr ty env channels)))
            (cond
              ((and (pair? arr) (eq? (car arr) 'open-array)) (caddr arr))
              ((pair? arr) (- (length arr) 1))
              (else 0))))
         (else 0))))

    ;; succ(x): next enum/integer value
    ((eq? (car expr) 'succ)
     (+ (eval-expr (cadr expr) env channels) 1))

    ;; pred(x): previous enum/integer value
    ((eq? (car expr) 'pred)
     (- (eval-expr (cadr expr) env channels) 1))

    ;; ord(x): convert to integer (identity for integer-backed enums)
    ((eq? (car expr) 'ord)
     (eval-expr (cadr expr) env channels))

    ;; val(n, T): convert integer to typed value (identity for int-backed enums)
    ;; S-expression: (val int-expr type-expr)
    ((eq? (car expr) 'val)
     (let* ((n (eval-expr (cadr expr) env channels))
            (ty (caddr expr)))
       ;; Range-check for enum
       (if (and (pair? ty) (eq? (car ty) 'enum-type))
           (let ((count (length (cdr ty))))
             (if (or (< n 0) (>= n count))
                 (error (string-append "val: index " (number->string n)
                                       " out of range for enum with "
                                       (number->string count) " values"))
                 n))
           n)))

    ;; ================================================================
    ;; rep(e, T): abstract enum value → representation encoding
    ;; (rep value-expr type-name-expr) → integer
    ;; ================================================================
    ((eq? (car expr) 'rep)
     (let* ((val (eval-expr (cadr expr) env channels))
            (type-expr (caddr expr))
            (type-name (cond
                        ((and (pair? type-expr) (eq? (car type-expr) 'id))
                         (symbol->string (cadr type-expr)))
                        ((string? type-expr) type-expr)
                        (else #f)))
            (table (if type-name (repr-lookup type-name) #f)))
       (if (not table)
           ;; No encoding table — rep is identity (type not registered)
           val
           ;; The elaborator resolves enum names to their encoding values.
           ;; So the value IS already the encoding. rep is identity when
           ;; the input uses the same encoding as the target type.
           ;; For cross-encoding (different represents types), do lookup:
           ;; find the entry whose encoding matches, return its encoding.
           ;; This is identity for same-type, re-encode for cross-type.
           (let loop ((entries table))
             (if (null? entries)
                 ;; Value not in table — it may be a raw ordinal (0-based index)
                 (if (< val (length table))
                     (cdr (list-ref table val))
                     (error (string-append "rep: value " (number->string val)
                                           " not found in encoding table for '"
                                           type-name "'")))
                 (if (= (cdar entries) val)
                     val  ;; value IS already the encoding — identity
                     (loop (cdr entries))))))))

    ;; ================================================================
    ;; abstract(e): representation encoding → abstract enum ordinal
    ;; (abstract value-expr) → integer (enum ordinal)
    ;; ================================================================
    ((eq? (car expr) 'abstract)
     (let* ((val (eval-expr (cadr expr) env channels)))
       ;; The elaborator uses encoding values as enum constants.
       ;; abstract(encoding) → enum ordinal. Search all tables for match.
       ;; Since the elaborator already uses encoding values, abstract
       ;; returns the value itself (it IS the abstract representation).
       ;; But we validate: the value must appear in some encoding table.
       (let search ((regs *repr-registry*))
         (if (null? regs)
             ;; No tables or no match — return value as-is (best effort)
             val
             (let ((table (cdar regs)))
               (let loop ((entries table))
                 (if (null? entries)
                     (search (cdr regs))
                     (if (= (cdar entries) val)
                         val  ;; found — value is a valid encoding
                         (loop (cdr entries))))))))))

    ;; ================================================================
    ;; decode(e, T): raw bits → abstract enum (explicit type)
    ;; (decode value-expr type-name-expr) → integer (enum ordinal)
    ;; ================================================================
    ((eq? (car expr) 'decode)
     (let* ((val (eval-expr (cadr expr) env channels))
            (type-expr (caddr expr))
            (type-name (cond
                        ((and (pair? type-expr) (eq? (car type-expr) 'id))
                         (symbol->string (cadr type-expr)))
                        ((string? type-expr) type-expr)
                        (else #f)))
            (table (if type-name (repr-lookup type-name) #f)))
       (if (not table)
           ;; No table — return value as-is (best effort)
           val
           ;; Validate that the bit pattern exists in the encoding table.
           ;; Return the value itself (since elaborator uses encoding values).
           ;; Per manual: invalid bit pattern is a checked runtime error.
           (let loop ((entries table))
             (if (null? entries)
                 (error (string-append "decode: invalid bit pattern "
                                       (number->string val) " for type '"
                                       type-name "'"))
                 (if (= (cdar entries) val)
                     val  ;; valid encoding value
                     (loop (cdr entries))))))))

    ;; ================================================================
    ;; bitsize(T) and bytesize(T)
    ;; ================================================================
    ;; These compute the bit-width of a type at runtime.
    ;; (bitsize type-expr) → integer
    ;; (bytesize type-expr) → integer

    ((eq? (car expr) 'bitsize)
     (let ((ty (cadr expr)))
       (cond
         ;; integer type with ranges (nat/int)
         ((and (pair? ty) (eq? (car ty) 'integer)
               (pair? (car (cddddr ty))))
          (let* ((ranges (car (cddddr ty)))
                 (lo (car ranges)) (hi (cadr ranges)))
            (if (and (number? lo) (number? hi))
                (if (caddr ty)
                    ;; signed int
                    (let ((bits-lo (if (>= lo 0) (+ (interp-ceiling-log2 (+ lo 1)) 1)
                                       (+ (interp-ceiling-log2 (- lo)) 1)))
                          (bits-hi (if (>= hi 0) (+ (interp-ceiling-log2 (+ hi 1)) 1)
                                       (+ (interp-ceiling-log2 (- hi)) 1))))
                      (max 1 (max bits-lo bits-hi)))
                    ;; unsigned nat
                    (interp-ceiling-log2 (+ (- hi lo) 1)))
                (error "bitsize: non-constant range"))))
         ;; integer type with width, no ranges (bits/sbits)
         ((and (pair? ty) (eq? (car ty) 'integer)
               (number? (cadddr ty)) (null? (car (cddddr ty))))
          (cadddr ty))
         ((and (pair? ty) (eq? (car ty) 'boolean))  1)
         ((and (pair? ty) (eq? (car ty) 'enum-type))
          (interp-ceiling-log2 (length (cdr ty))))
         ;; If it's already a number (pre-folded by elaborator), return it
         ((number? ty) ty)
         (else (error "bitsize: unsupported type")))))

    ((eq? (car expr) 'bytesize)
     (let ((bits (eval-expr (list 'bitsize (cadr expr)) env channels)))
       (quotient (+ bits 7) 8)))

    ;; ================================================================
    ;; Bit range: x{hi:lo}
    ;; ================================================================
    ;; S-expression: (bits expr hi-expr lo-expr)
    ;; Extract bits hi down to lo inclusive: (x >> lo) & ((1 << (hi-lo+1)) - 1)

    ((eq? (car expr) 'bits)
     (let* ((x  (eval-expr (cadr expr) env channels))
            (hi (eval-expr (caddr expr) env channels))
            (lo (eval-expr (cadddr expr) env channels))
            (width (+ (- hi lo) 1))
            (mask (- (arithmetic-shift 1 width) 1)))
       (bitwise-and (arithmetic-shift x (- lo)) mask)))

    ;; ================================================================
    ;; Reduce expressions
    ;; ================================================================
    ;; (reduce-add "i" count-expr body-expr)
    ;; (reduce-mul "i" count-expr body-expr)
    ;; (reduce-and "i" count-expr body-expr)
    ;; (reduce-or  "i" count-expr body-expr)
    ;; (reduce-xor "i" count-expr body-expr)
    ;; Iterate i from 0 to count-1, accumulate with operator.

    ((eq? (car expr) 'reduce-add)
     (interp-reduce expr env channels + 0))

    ((eq? (car expr) 'reduce-mul)
     (interp-reduce expr env channels * 1))

    ((eq? (car expr) 'reduce-and)
     (interp-reduce expr env channels bitwise-and -1))

    ((eq? (car expr) 'reduce-or)
     (interp-reduce expr env channels bitwise-ior 0))

    ((eq? (car expr) 'reduce-xor)
     (interp-reduce expr env channels bitwise-xor 0))


    ;; ================================================================
    ;; Set types (bitmask over enum ordinals)
    ;; ================================================================
    ((eq? (car expr) 'set-lit)
     (let ((elems (cddr expr)))
       (let loop ((es elems) (mask 0))
         (if (null? es) mask
             (let ((v (eval-expr (car es) env channels)))
               (loop (cdr es) (bitwise-ior mask (arithmetic-shift 1 v))))))))
    ;; set-literal: (set-literal (id field) "VAL1" "VAL2" ...)
    ;; Members may be strings (constant names) or expressions.
    ;; Evaluates each member and builds a bitmask (same as set-lit).
    ((eq? (car expr) 'set-literal)
     (let ((elems (cddr expr)))
       (let loop ((es elems) (mask 0))
         (if (null? es) mask
             (let* ((e (car es))
                    ;; String members are constant names — wrap as id for lookup
                    (v (if (string? e)
                           (eval-expr (list 'id (string->symbol e)) env channels)
                           (eval-expr e env channels))))
               (loop (cdr es) (bitwise-ior mask (arithmetic-shift 1 v))))))))
    ((eq? (car expr) 'set-empty) 0)
    ((eq? (car expr) 'set-union)
     (bitwise-ior (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) 'set-intersect)
     (bitwise-and (eval-expr (cadr expr) env channels)
                  (eval-expr (caddr expr) env channels)))
    ((eq? (car expr) 'set-diff)
     (let ((a (eval-expr (cadr expr) env channels))
           (b (eval-expr (caddr expr) env channels)))
       (bitwise-and a (bitwise-not b))))
    ((eq? (car expr) 'set-member)
     (let ((elem (eval-expr (cadr expr) env channels))
           (s    (eval-expr (caddr expr) env channels)))
       (if (not (= 0 (bitwise-and s (arithmetic-shift 1 elem)))) 1 0)))
    ((eq? (car expr) 'set-eq)
     (if (= (eval-expr (cadr expr) env channels)
            (eval-expr (caddr expr) env channels)) 1 0))
    ((eq? (car expr) 'set-ne)
     (if (not (= (eval-expr (cadr expr) env channels)
                 (eval-expr (caddr expr) env channels))) 1 0))

    ;; Open-array runtime bounds
    ((eq? (car expr) 'array-first)
     (let ((arr (eval-expr (cadr expr) env channels)))
       (cond
         ((and (pair? arr) (eq? (car arr) 'open-array)) (cadr arr))
         ((pair? arr) 0)
         (else (error "array-first on non-array")))))
    ((eq? (car expr) 'array-last)
     (let ((arr (eval-expr (cadr expr) env channels)))
       (cond
         ((and (pair? arr) (eq? (car arr) 'open-array)) (caddr arr))
         ((pair? arr) (- (length arr) 1))
         (else (error "array-last on non-array")))))

    ;; call-qualified: (call-qualified "Module" "proc" arg1 arg2 ...)
    ;; Qualified procedure call — look up "Module.proc" or "proc" in proc table.
    ((eq? (car expr) 'call-qualified)
     (let* ((mod-name (cadr expr))
            (proc-name (caddr expr))
            (raw-args (cdddr expr))
            (full-name (string-append mod-name "." proc-name))
            ;; Try qualified name first, then unqualified
            (entry-q (assoc full-name *proc-table*))
            (entry-u (if (not entry-q) (assoc proc-name *proc-table*) #f))
            (entry (or entry-q entry-u)))
       (if (not entry)
           ;; Not in proc-table — try foreign registry (FFI)
           (call-or-foreign proc-name raw-args env channels)
           (let* ((proc-info (cdr entry))
                  (params (car proc-info))
                  (body (cadr proc-info))
                  (proc-kind (if (>= (length proc-info) 3) (caddr proc-info) 'proc))
                  (call-env (env-empty))
                  (saved-ctx *call-context*))
             ;; Bind parameters
             (let bind-loop ((ps params) (ra raw-args) (ce call-env))
               (if (null? ps)
                   ;; Execute body; return value = binding of proc-name in call-env
                   (let ((ce2 (env-set ce proc-name 0)))
                     (set! *call-context* proc-kind)
                     (let ((result (interp-stmt body ce2 channels '())))
                       (set! *call-context* saved-ctx)
                       (cond
                         ((eq? (car result) 'done)
                          (env-lookup (cadr result) proc-name))
                         ((eq? (car result) 'error)
                          (error (cadr result)))
                         (else 0))))
                   (let* ((p (car ps))
                          (pname (if (and (pair? p) (> (length p) 1))
                                     (cadr p) (if (pair? p) (car p) p)))
                          (pmode (if (and (pair? p) (> (length p) 2))
                                     (caddr p) '-))
                          (has-default (and (pair? p) (> (length p) 4)))
                          (default-expr (if has-default (car (cddddr p)) #f))
                          (arg-expr (if (null? ra) #f (car ra)))
                          (rest-ra (if (null? ra) '() (cdr ra))))
                     (cond
                       ((eq? pmode '-)
                        (let ((val (cond
                                     (arg-expr (eval-expr arg-expr env channels))
                                     (default-expr (eval-expr default-expr env channels))
                                     (else 0))))
                          (bind-loop (cdr ps) rest-ra
                                     (env-set ce pname val))))
                       ((or (eq? pmode '+) (eq? pmode '+-))
                        (if (and arg-expr (pair? arg-expr)
                                 (eq? (car arg-expr) 'id))
                            (let* ((caller-name (symbol->string (cadr arg-expr)))
                                   (caller-box (env-get-box env caller-name)))
                              (bind-loop (cdr ps) rest-ra
                                         (env-set ce pname
                                                  (make-ref-cell caller-box))))
                            (let ((val (if arg-expr
                                           (eval-expr arg-expr env channels)
                                           0)))
                              (bind-loop (cdr ps) rest-ra
                                         (env-set ce pname val)))))
                       (else
                        (let ((val (cond
                                     (arg-expr (eval-expr arg-expr env channels))
                                     (default-expr (eval-expr default-expr env channels))
                                     (else 0))))
                          (bind-loop (cdr ps) rest-ra
                                     (env-set ce pname val))))))))))))

    (else
     (error (string-append "Unknown expression node: "
                           (symbol->string (car expr)))))))

;; ====================================================================
;; 6. Statement interpreter (returns updated env or 'blocked)
;; ====================================================================

;; The interpreter uses continuation-passing style internally.
;; Each step returns either:
;;   ('done env trace)        — completed, with updated env and trace
;;   ('blocked action env k)  — waiting on channel; action = (send ch val) or (recv ch)
;;   ('error msg)             — runtime error

(define (interp-stmt stmt env channels trace)
  (cond
    ((not (pair? stmt))
     (list 'done env trace))

    ;; Sequential composition: (seq s1 s2 ...) or (sequence s1 s2 ...)
    ((memq (car stmt) '(seq sequence))
     (interp-seq (cdr stmt) env channels trace))

    ;; M3-style block: (block (decls D1 D2 ...) (body S1 S2 ...))
    ;; New scope: process declarations (var, proc, task), execute body,
    ;; pop scope.  Procedures and tasks declared inside the block are
    ;; visible to subsequent body statements via *proc-table*.
    ((eq? (car stmt) 'block)
     (let* ((marker (env-scope-marker env))
            ;; Save procedure table so block-local procs are popped too
            (saved-procs *proc-table*))
       (let process-decls
         ((decls (cdr (assq-from stmt 'decls)))
          (e marker))
         (if (null? decls)
             ;; Decls processed; execute body
             (let* ((body-stmts (cdr (assq-from stmt 'body)))
                    (result (interp-seq body-stmts e channels trace)))
               (set! *proc-table* saved-procs)  ; pop block-local procs
               (cond
                 ((eq? (car result) 'done)
                  (list 'done (env-pop-to-marker (cadr result) marker)
                        (caddr result)))
                 (else result)))
             ;; Process one declaration
             (let ((d (car decls)))
               (cond
                 ((and (pair? d) (memq (car d) '(var-decl)))
                  (let* ((name (cadr d))
                         (ty (caddr d)))
                    (process-decls (cdr decls)
                                    (env-set e name (type-default ty)))))
                 ((and (pair? d) (memq (car d) '(var-decl-init)))
                  (let* ((name (cadr d))
                         (ty (caddr d))
                         (raw-val (eval-expr (cadddr d) e channels))
                         (val (resolve-unpack raw-val ty)))
                    (process-decls (cdr decls)
                                    (env-set e name (type-check-assign ty val)))))
                 ;; New format: (var1 (decl1 (id name) type init-or-none))
                 ((and (pair? d) (eq? (car d) 'var1))
                  (let* ((decl1 (cadr d))
                         (id-node (cadr decl1))
                         (name (let ((n (cadr id-node)))
                                 (if (symbol? n) (symbol->string n) n)))
                         (ty (caddr decl1))
                         (init-part (cadddr decl1)))
                    (if (eq? init-part 'none)
                        (process-decls (cdr decls)
                                        (env-set e name (type-default ty)))
                        (let* ((raw-val (eval-expr init-part e channels))
                               (val (resolve-unpack raw-val ty)))
                          (process-decls (cdr decls)
                                          (env-set e name (type-check-assign ty val)))))))
                 ((and (pair? d) (or (eq? (car d) 'chp-proc-def)
                                     (eq? (car d) 'chp-task-def)
                                     (eq? (car d) 'proc-def)
                                     (eq? (car d) 'task-def)))
                  ;; Register in proc table; format:
                  ;; (chp-proc-def "name" (formals ...) ret-type body)
                  (let* ((pname (cadr d))
                         (formals (cdr (assq-from d 'formals)))
                         (body (last-elem d))
                         (kind (if (or (eq? (car d) 'chp-task-def)
                                       (eq? (car d) 'task-def))
                                   'task 'proc)))
                    (proc-table-add!/kind pname formals body kind))
                  (process-decls (cdr decls) e))
                 (else
                  ;; Skip unknown decl forms (or treat as stmts)
                  (process-decls (cdr decls) e))))))))

    ;; CHP block: (chp-block stmt ...) — wraps statements
    ;; Old format: single child. New format: multiple children.
    ((memq (car stmt) '(chp-block sequence))
     (if (null? (cddr stmt))
         (interp-stmt (cadr stmt) env channels trace)
         (interp-seq (cdr stmt) env channels trace)))

    ;; Reveal of process method bodies: (reveal-proc-method "name" body)
    ;;                                  (reveal-task-method "name" body)
    ;; These appear inside a process body to provide method implementations
    ;; for the methods declared in the process type.  We register them in
    ;; the procedure table so calls within the process body resolve.
    ((eq? (car stmt) 'reveal-proc-method)
     (let ((mname (cadr stmt))
           (body (caddr stmt)))
       (proc-table-add!/kind mname '() body 'proc))
     (list 'done env trace))

    ((eq? (car stmt) 'reveal-task-method)
     (let ((mname (cadr stmt))
           (body (caddr stmt)))
       (proc-table-add!/kind mname '() body 'task))
     (list 'done env trace))

    ;; Inline proc/task definition appearing inside a chp body:
    ;; (chp-proc-def "name" (formals ...) ret-type body)
    ;; (chp-task-def "name" (formals ...) ret-type body)
    ;; Same as the block form but standalone — register in proc table.
    ((or (eq? (car stmt) 'chp-proc-def)
         (eq? (car stmt) 'chp-task-def))
     (let* ((pname (cadr stmt))
            (formals (cdr (assq-from stmt 'formals)))
            (body (last-elem stmt))
            (kind (if (eq? (car stmt) 'chp-task-def) 'task 'proc)))
       (proc-table-add!/kind pname formals body kind)
       (list 'done env trace)))

    ;; Variable declaration: (var-decl name type)
    ((memq (car stmt) '(var-decl))
     (let* ((name (cadr stmt))
            (ty (caddr stmt))
            (init (type-default ty)))
       (var-type-set! name ty)
       (list 'done (env-set env name init) trace)))

    ;; Variable declaration with init: (var-decl-init name type val)
    ((memq (car stmt) '(var-decl-init))
     (let* ((name (cadr stmt))
            (ty (caddr stmt))
            (init-expr (cadddr stmt))
            (raw-val (eval-expr init-expr env channels))
            (val (resolve-unpack raw-val ty)))
       (list 'done (env-set env name (type-check-assign ty val)) trace)))

    ;; New format: (var1 (decl1 (id name) type init-or-none))
    ((eq? (car stmt) 'var1)
     (let* ((decl1 (cadr stmt))
            (id-node (cadr decl1))
            (name (let ((n (cadr id-node))) (if (symbol? n) (symbol->string n) n)))
            (ty (caddr decl1))
            (init-part (cadddr decl1)))
       (if (eq? init-part 'none)
           (let ((init (type-default ty)))
             (var-type-set! name ty)
             (list 'done (env-set env name init) trace))
           (let* ((raw-val (eval-expr init-part env channels))
                  (val (resolve-unpack raw-val ty)))
             (list 'done (env-set env name (type-check-assign ty val)) trace)))))

    ;; Variable declaration with inferred type: (var-decl-infer name init-expr)
    ;; Type is inferred by the elaborator; interpreter just evaluates and binds.
    ((memq (car stmt) '(var-decl-infer))
     (let* ((name (cadr stmt))
            (init-expr (caddr stmt))
            (val (eval-expr init-expr env channels)))
       (list 'done (env-set env name val) trace)))

    ;; Constant declaration: (const-def name expr) or (const (id name) expr)
    ;; Bind as const-binding so assignment is rejected.
    ((memq (car stmt) '(const-def const))
     (let* ((raw-name (cadr stmt))
            (name (if (and (pair? raw-name) (eq? (car raw-name) 'id))
                      (let ((n (cadr raw-name)))
                        (if (symbol? n) (symbol->string n) n))
                      raw-name))
            (val (eval-expr (caddr stmt) env channels)))
       (list 'done (env-set env name `(const-binding ,val)) trace)))

    ;; Assignment: (assign lhs rhs)
    ;; Supports ident and array-access lvalues.
    ((eq? (car stmt) 'assign)
     (let* ((lhs (cadr stmt))
            (rhs (caddr stmt))
            (raw-val (eval-expr rhs env channels))
            ;; Resolve unpack-pending if target has a known record type
            (val (if (and (pair? raw-val) (eq? (car raw-val) 'unpack-pending)
                         (pair? lhs) (eq? (car lhs) 'id))
                     (let ((ty (var-type-lookup (symbol->string (cadr lhs)))))
                       (if ty (resolve-unpack raw-val ty) raw-val))
                     raw-val)))
       (cond
         ((eq? (car lhs) 'id)
          ;; Check for assignment to const
          (let* ((name (symbol->string (cadr lhs)))
                 (cur (env-lookup env name)))
            (if (and (pair? cur) (eq? (car cur) 'const-binding))
                (error (string-append "Semantic error: assignment to constant '"
                                      name "'."))))
          ;; Apply type-check (truncation for bits, range check for nat)
          (let* ((name (symbol->string (cadr lhs)))
                 (ty (var-type-lookup name))
                 (checked (if (and ty (number? val))
                              (type-check-assign ty val)
                              val)))
            (env-update! env name checked)
            (list 'done env trace)))
         ((eq? (car lhs) 'array-access)
          (let* ((base (cadr lhs))
                 (idx-expr (caddr lhs))
                 (idx (eval-expr idx-expr env channels))
                 (arr-name (if (and (pair? base) (eq? (car base) 'id))
                               (symbol->string (cadr base))
                               (error "Complex array base in assignment")))
                 (arr (env-lookup env arr-name)))
            (cond
              ((vec-array? arr) (vec-array-set! arr idx val))
              ((sparse-array? arr) (sparse-array-set! arr idx val))
              ((array-slice-view? arr) (array-slice-view-set! arr idx val))
              ((and (pair? arr) (list? arr)) (list-set! arr idx val))
              (else (error (string-append "Assignment to non-array: " arr-name))))
            (list 'done env trace)))
         ;; Field access on record: (member-access (id name) field)
         ((eq? (car lhs) 'member-access)
          (let* ((base (cadr lhs))
                 (field-name (if (symbol? (caddr lhs))
                                 (symbol->string (caddr lhs))
                                 (caddr lhs)))
                 (rec-name (if (and (pair? base) (eq? (car base) 'id))
                               (symbol->string (cadr base))
                               (error "Complex record base in field assignment")))
                 (rec (env-lookup env rec-name)))
            ;; rec should be an alist: update the field entry
            (if (and (pair? rec) (pair? (car rec)) (string? (caar rec)))
                (let ((entry (assoc field-name rec)))
                  (if entry
                      (set-cdr! entry val)
                      (error (string-append "No field '" field-name
                                            "' in record '" rec-name "'"))))
                (error (string-append "Field assign on non-record: " rec-name)))
            (list 'done env trace)))
         (else (error "Complex lvalue not yet supported")))))

    ;; Ghost assignment: (ghost-assign lhs rhs)
    ((eq? (car stmt) 'ghost-assign)
     (let* ((lhs (cadr stmt))
            (rhs (caddr stmt))
            (val (eval-expr rhs env channels))
            (name (if (eq? (car lhs) 'id) (symbol->string (cadr lhs))
                      (error "Complex ghost lvalue"))))
       (env-update! env name val)
       (list 'done env (append trace (list (list 'ghost name val))))))

    ;; Post-increment: (post-inc (id name)) → name := name + 1
    ((eq? (car stmt) 'post-inc)
     (let* ((lhs (cadr stmt))
            (name (if (and (pair? lhs) (eq? (car lhs) 'id))
                      (symbol->string (cadr lhs))
                      (error "post-inc: lvalue must be (id name)")))
            (cur (env-lookup env name))
            (ty (var-type-lookup name))
            (new-val (+ cur 1))
            (checked (if (and ty (number? new-val))
                         (type-check-assign ty new-val)
                         new-val)))
       (env-update! env name checked)
       (list 'done env trace)))

    ;; Post-decrement: (post-dec (id name)) → name := name - 1
    ((eq? (car stmt) 'post-dec)
     (let* ((lhs (cadr stmt))
            (name (if (and (pair? lhs) (eq? (car lhs) 'id))
                      (symbol->string (cadr lhs))
                      (error "post-dec: lvalue must be (id name)")))
            (cur (env-lookup env name))
            (ty (var-type-lookup name))
            (new-val (- cur 1))
            (checked (if (and ty (number? new-val))
                         (type-check-assign ty new-val)
                         new-val)))
       (env-update! env name checked)
       (list 'done env trace)))

    ;; Send: (send port-expr val-expr)
    ((eq? (car stmt) 'send)
     (let* ((port (cadr stmt))
            (val-expr (caddr stmt))
            (port-name (if (eq? (car port) 'id) (symbol->string (cadr port))
                           (error "Complex port in send")))
            (val (eval-expr val-expr env channels)))
       (list 'blocked (list 'send port-name val) env
             (lambda (new-env)
               (list 'done new-env
                     (append trace (list (list 'send port-name val))))))))

    ;; Receive: (recv port-expr var-expr)
    ((eq? (car stmt) 'recv)
     (let* ((port (cadr stmt))
            (var (caddr stmt))
            (port-name (if (eq? (car port) 'id) (symbol->string (cadr port))
                           (error "Complex port in recv")))
            (var-name (if (eq? (car var) 'id) (symbol->string (cadr var))
                          (error "Complex var in recv"))))
       (list 'blocked (list 'recv port-name) env
             (lambda (new-env val)
               (env-update! new-env var-name val)
               (list 'done new-env
                     (append trace (list (list 'recv port-name val))))))))

    ;; Receive-discard: (recv-discard port-expr)
    ;; Per manual: L? or L?_ — receive and discard the value.
    ;; Blocks until sender ready, then discards.
    ((eq? (car stmt) 'recv-discard)
     (let* ((port (cadr stmt))
            (port-name (if (eq? (car port) 'id) (symbol->string (cadr port))
                           (error "Complex port in recv-discard"))))
       (list 'blocked (list 'recv port-name) env
             (lambda (new-env val)
               ;; Discard val — do not store it anywhere
               (list 'done new-env
                     (append trace (list (list 'recv-discard port-name))))))))

    ;; Nondeterministic selection: (sel guard1 guard2 ...) or (nondet-if ...)
    ;; Separator : — if multiple guards true, pick first.
    ;; Behavior on no-true-guard depends on calling context:
    ;;   procedure: ABORT
    ;;   task / chp: skip (treat as done) — caller may loop and retry
    ((memq (car stmt) '(sel nondet-if))
     (let ((result (interp-sel-nd (cdr stmt) env channels trace)))
       (cond
         ((eq? (car result) 'sel-done) (cons 'done (cdr result)))
         ((eq? (car result) 'sel-none)
          (if (eq? *call-context* 'proc)
              (list 'error
                    "no guard true in selection (procedure context = abort)")
              (cons 'done (cdr result))))
         (else result))))

    ;; Deterministic selection: (det-sel guard1 guard2 ...) or (if ...)
    ;; Separator [] — guards must be mutually exclusive.
    ;; If >1 true: IMMEDIATE ERROR (programming bug).
    ;; If 0 true: same procedure-vs-task rule as nondet sel.
    ((memq (car stmt) '(det-sel if))
     (let ((result (interp-sel-det (cdr stmt) env channels trace)))
       (cond
         ((eq? (car result) 'sel-done) (cons 'done (cdr result)))
         ((eq? (car result) 'sel-none)
          (if (eq? *call-context* 'proc)
              (list 'error
                    "no guard true in deterministic selection (procedure = abort)")
              (cons 'done (cdr result))))
         (else result))))

    ;; Loop: (loop body) or (do ...) or (nondet-do ...) — equivalent to *[true -> body]
    ;; body may be a sel (guarded loop) or any other statement
    ;; For (do ...), guards are direct children: (do (g1 s1) (g2 s2))
    ((memq (car stmt) '(loop do nondet-do))
     ;; Two formats:
     ;; 1. Elaborated: (do (if (#t (GUARD BODY...)))) — single guard wrapped in if
     ;;    Unwrap the if and treat the inner guards as a det-sel.
     ;; 2. Parser raw: (do (GUARD1 BODY...) (GUARD2 BODY...)) — bare-pair guards
     ;;    Wrap as (det-sel guard...) for interp-loop.
     ;; 3. Old format: (do (sel ...)) or (do (det-sel ...)) — already selection
     (let ((children (cdr stmt)))
       (cond
         ;; Format 1: (do (if (#t guard-pairs...)))
         ;; The elaborator wraps *[g -> S] as (do (if (#t (g S))))
         ;; Unwrap: extract the guard pairs from inside the if.
         ((and (pair? children)
               (pair? (car children))
               (eq? (car (car children)) 'if)
               (pair? (cdr (car children)))
               (pair? (cadr (car children)))
               (eq? (car (cadr (car children))) #t))
          ;; Inner structure: (if (#t inner-guards...))
          ;; The guard pairs are (cdr (#t inner-guards...)) = inner-guards
          (let ((inner (cdr (cadr (car children)))))
            (interp-loop (cons 'det-sel inner) env channels trace)))
         ;; Format 3: (do (sel ...)) or (do (det-sel ...)) etc.
         ((and (pair? children)
               (pair? (car children))
               (memq (car (car children)) '(sel nondet-if if det-sel sequence seq)))
          (interp-loop (car children) env channels trace))
         ;; Format 2: bare-pair guards
         (else
          (interp-loop (cons 'det-sel children) env channels trace)))))

    ;; Procedure/task call as statement: (apply (id name) arg1 arg2 ...)
    ;; Execute the procedure body as statements (for side effects).
    ;; +/+- params are pass-by-reference (write-through to caller).
    ;;
    ;; Procedure (kind = 'proc): real call. Sets *call-context* to 'proc
    ;; for the body, so any selection with no true guard aborts.
    ;; Task (kind = 'task): inlined. Sets *call-context* to 'task,
    ;; so selection with no true guard waits/blocks.
    ((eq? (car stmt) 'apply)
     (let* ((callee (cadr stmt))
            (proc-name (if (and (pair? callee) (eq? (car callee) 'id))
                           (symbol->string (cadr callee))
                           (if (string? callee) callee
                               (error "apply: callee must be (id name)"))))
            (raw-args (cddr stmt))
            (proc-info (proc-table-lookup proc-name))
            (proc-kind (proc-table-lookup-kind proc-name)))
       (if proc-info
           (let* ((params (car proc-info))
                  (body (cadr proc-info))
                  (call-env (env-empty))
                  (saved-context *call-context*))
             ;; Bind parameters according to mode
             (let bind-loop ((ps params) (ra raw-args) (ce call-env))
               (if (null? ps)
                   ;; Execute body as a statement in call-env, with the
                   ;; calling context set to proc/task.
                   ;; Pre-bind proc-name to 0 for Pascal-style return value.
                   (let ((ce2 (env-set ce proc-name 0)))
                     (set! *call-context* proc-kind)
                     (let ((result (interp-stmt body ce2 channels trace)))
                       (set! *call-context* saved-context)
                       (if (eq? (car result) 'done)
                           ;; Return caller's env (ref-cells already wrote through)
                           (list 'done env (caddr result))
                           result)))
                   (let* ((p (car ps))
                          (pname (if (and (pair? p) (> (length p) 1))
                                     (cadr p) (if (pair? p) (car p) p)))
                          (pmode (if (and (pair? p) (> (length p) 2))
                                     (caddr p) '-))
                          (has-default (and (pair? p) (> (length p) 4)))
                          (default-expr (if has-default (car (cddddr p)) #f))
                          (arg-expr (if (null? ra) #f (car ra)))
                          (rest-ra (if (null? ra) '() (cdr ra))))
                     (cond
                       ;; - (input): pass by value
                       ((eq? pmode '-)
                        (let ((val (cond
                                     (arg-expr (eval-expr arg-expr env channels))
                                     (default-expr (eval-expr default-expr env channels))
                                     (else 0))))
                          (bind-loop (cdr ps) rest-ra
                                     (env-set ce pname val))))
                       ;; + or +- (output/VAR): pass by reference
                       ((or (eq? pmode '+) (eq? pmode '+-))
                        (if (and arg-expr (pair? arg-expr)
                                 (eq? (car arg-expr) 'id))
                            (let* ((caller-name (symbol->string (cadr arg-expr)))
                                   (caller-box (env-get-box env caller-name)))
                              (bind-loop (cdr ps) rest-ra
                                         (env-set ce pname
                                                  (make-ref-cell caller-box))))
                            (let ((val (if arg-expr
                                           (eval-expr arg-expr env channels)
                                           0)))
                              (bind-loop (cdr ps) rest-ra
                                         (env-set ce pname val)))))
                       (else
                        (let ((val (cond
                                     (arg-expr (eval-expr arg-expr env channels))
                                     (default-expr (eval-expr default-expr env channels))
                                     (else 0))))
                          (bind-loop (cdr ps) rest-ra
                                     (env-set ce pname val)))))))))
           ;; Not in proc table — try foreign registry
           (begin
             (call-or-foreign proc-name raw-args env channels)
             (list 'done env trace)))))

    ;; Skip (list form — bare symbol handled by non-pair check above)
    ((eq? (car stmt) 'skip)
     (list 'done env trace))

    ;; Assert: (assert expr)
    ((eq? (car stmt) 'assert)
     (let ((val (eval-expr (cadr stmt) env channels)))
       (if (= val 0)
           (list 'error "Assertion failed")
           (list 'done env trace))))

    ;; Void procedure call: (apply (id name) arg1 arg2 ...)
    ;; Evaluate as an expression (which executes the procedure body
    ;; including +- side effects), then discard the return value.
    ((eq? (car stmt) 'apply)
     (eval-expr stmt env channels)
     (list 'done env trace))

    ;; Print: (print expr)
    ;; Supports string escape sequences: \n, \t, \\, \"
    ((eq? (car stmt) 'print)
     (let ((val (eval-expr (cadr stmt) env channels)))
       (if (string? val)
           (display (unescape-string val))
           (display val))
       (newline)
       (list 'done env trace)))

    ;; Ghost var declarations
    ((eq? (car stmt) 'ghost-var-decl)
     (let* ((name (cadr stmt))
            (ty (caddr stmt))
            (init (type-default ty)))
       (list 'done (env-set env name init)
             (append trace (list (list 'ghost-decl name init))))))

    ((eq? (car stmt) 'ghost-var-decl-init)
     (let* ((name (cadr stmt))
            (ty (caddr stmt))
            (init-expr (cadddr stmt))
            (val (eval-expr init-expr env channels)))
       (list 'done (env-set env name (type-check-assign ty val))
             (append trace (list (list 'ghost-decl name val))))))

    ;; Parallel composition: (par s1 s2 ...) or (parallel s1 s2 ...)
    ;; Interleaved execution: each branch in round-robin, all share env.
    ((memq (car stmt) '(par parallel))
     (interp-par (cdr stmt) env channels trace))

    ;; Simple-if: #[ G -> S ] — if guard true execute, else skip
    ;; S-expression: (simple-if (guard expr body ...) ... (else-guard body ...))
    ((eq? (car stmt) 'simple-if)
     (let ((guards (cdr stmt)))
       (let loop ((gs guards))
         (if (null? gs)
             (list 'done env trace)  ; no guard true → skip
             (let* ((g (car gs)))
               (cond
                 ;; else-guard/else: always fires if we reach it
                 ((memq (car g) '(else-guard else))
                  (let* ((marker (env-scope-marker env))
                         (result (interp-seq (cdr g) marker channels trace)))
                    (if (eq? (car result) 'done)
                        (list 'done (env-pop-to-marker (cadr result) marker)
                              (caddr result))
                        result)))
                 ;; normal guard (cspc bare-pair or legacy tagged)
                 (else
                  (let* ((gexpr (guard-expr g))
                         (guard-val (eval-expr gexpr env channels)))
                    (if (not (= (guard-val->number guard-val) 0))
                        (let* ((marker (env-scope-marker env))
                               (result (interp-seq (guard-body g) marker channels trace)))
                          (if (eq? (car result) 'done)
                              (list 'done (env-pop-to-marker (cadr result) marker)
                                    (caddr result))
                              result))
                        (loop (cdr gs)))))))))))

    ;; Counted loop: (counted-loop var count body ...)
    ;; Produced by elaborator from <i:N:body>
    ((eq? (car stmt) 'counted-loop)
     (let* ((var-name (cadr stmt))
            (n-expr (caddr stmt))
            (body-stmts (cdddr stmt))
            (n (eval-expr n-expr env channels)))
       (if (<= n 0)
           (list 'done env trace)
           (interp-elab-loop var-name n
                             (if (null? (cdr body-stmts))
                                 (car body-stmts)
                                 (cons 'sequence body-stmts))
                             0 env channels trace))))

    ;; Abort: process halts immediately with error
    ((eq? (car stmt) 'abort)
     (let ((msg (if (> (length stmt) 1)
                    (let ((m (eval-expr (cadr stmt) env channels)))
                      (if (string? m) m (number->string m)))
                    "abort")))
       (list 'error (string-append "ABORT: " msg))))

    ;; M3-style nested block: (block (decls decl1 ...) (body stmt1 ...))
    ;; Push environment, process declarations, execute body, pop.
    ((eq? (car stmt) 'block)
     (let* ((decls-clause (cadr stmt))
            (body-clause  (caddr stmt))
            (marker (env-scope-marker env))
            ;; Process declarations: add bindings to scoped env
            (env-after-decls
             (let decl-loop ((ds (cdr decls-clause)) (e marker))
               (if (null? ds) e
                   (let ((d (car ds)))
                     (cond
                       ;; var-decl: bind with default value
                       ((and (pair? d) (memq (car d) '(var-decl)))
                        (let ((init (type-default (caddr d))))
                          (decl-loop (cdr ds) (env-set e (cadr d) init))))
                       ;; var-decl-init: bind with evaluated init
                       ((and (pair? d) (memq (car d) '(var-decl-init)))
                        (let* ((raw-val (eval-expr (cadddr d) e channels))
                               (val (resolve-unpack raw-val (caddr d))))
                          (decl-loop (cdr ds)
                                     (env-set e (cadr d)
                                              (type-check-assign (caddr d) val)))))
                       ;; New format: (var1 (decl1 (id name) type init-or-none))
                       ((and (pair? d) (eq? (car d) 'var1))
                        (let* ((decl1 (cadr d))
                               (id-node (cadr decl1))
                               (name (let ((n (cadr id-node)))
                                       (if (symbol? n) (symbol->string n) n)))
                               (ty (caddr decl1))
                               (init-part (cadddr decl1)))
                          (if (eq? init-part 'none)
                              (decl-loop (cdr ds)
                                         (env-set e name (type-default ty)))
                              (let* ((raw-val (eval-expr init-part e channels))
                                     (val (resolve-unpack raw-val ty)))
                                (decl-loop (cdr ds)
                                           (env-set e name
                                                    (type-check-assign ty val)))))))
                       ;; ghost-var-decl / ghost-var-decl-init
                       ((and (pair? d) (eq? (car d) 'ghost-var-decl))
                        (let ((init (type-default (caddr d))))
                          (decl-loop (cdr ds) (env-set e (cadr d) init))))
                       ((and (pair? d) (eq? (car d) 'ghost-var-decl-init))
                        (let ((val (eval-expr (cadddr d) e channels)))
                          (decl-loop (cdr ds) (env-set e (cadr d) val))))
                       ;; const-def/const: bind as read-only constant
                       ((and (pair? d) (memq (car d) '(const-def const)))
                        (let* ((raw-name (cadr d))
                               (name (if (and (pair? raw-name) (eq? (car raw-name) 'id))
                                         (let ((n (cadr raw-name)))
                                           (if (symbol? n) (symbol->string n) n))
                                         raw-name))
                               (val (eval-expr (caddr d) e channels)))
                          (decl-loop (cdr ds)
                                     (env-set e name
                                              `(const-binding ,val)))))
                       ;; chp-proc-def: register in proc table
                       ((and (pair? d) (eq? (car d) 'chp-proc-def))
                        (let* ((name (cadr d))
                               (formals-clause (caddr d))
                               (body-d (car (cddddr d)))
                               (params (if (and (pair? formals-clause)
                                                (eq? (car formals-clause) 'formals))
                                           (cdr formals-clause) '())))
                          (proc-table-add! name params body-d)
                          (decl-loop (cdr ds) e)))
                       ;; chp-task-def: register in proc table (tasks are inlined)
                       ((and (pair? d) (eq? (car d) 'chp-task-def))
                        (let* ((name (cadr d))
                               (formals-clause (caddr d))
                               (body-d (car (cddddr d)))
                               (params (if (and (pair? formals-clause)
                                                (eq? (car formals-clause) 'formals))
                                           (cdr formals-clause) '())))
                          (proc-table-add! name params body-d)
                          (decl-loop (cdr ds) e)))
                       ;; Unknown decl: skip
                       (else (decl-loop (cdr ds) e))))))))
       ;; Execute body statements
       (let ((result (interp-seq (cdr body-clause) env-after-decls channels trace)))
         (if (eq? (car result) 'done)
             ;; Pop scope: remove bindings added by the block
             (list 'done (env-pop-to-marker (cadr result) marker)
                   (caddr result))
             result))))

    ;; Method call as statement: (method-call obj method-name args ...)
    ;; Look up the method in the process type's method table (via proc-table)
    ;; and execute. For now, methods registered via reveal-proc-method /
    ;; reveal-task-method are in the proc table.
    ((eq? (car stmt) 'method-call)
     (let* ((method-name (caddr stmt))
            (raw-args (cdddr stmt)))
       ;; Delegate to regular call mechanism
       (interp-stmt `(apply (id ,(string->symbol method-name)) ,@raw-args) env channels trace)))

    ;; Elab loop (sequential): (elab-loop var N body) or (sequential-loop ...)
    ;; <i:N:body> — loop i from 0 to N-1, i is read-only
    ;; Unroll to (seq body[i=0] body[i=1] ... body[i=N-1])
    ;; so that the continuation-passing works through interp-seq.
    ((memq (car stmt) '(elab-loop sequential-loop))
     (let* ((var-name (cadr stmt))
            (n-expr (caddr stmt))
            (body (cadddr stmt))
            (n (eval-expr n-expr env channels)))
       (if (<= n 0)
           (list 'done env trace)
           ;; Build a sequence of (seq (assign i 0) body (assign i 1) body ...)
           ;; Actually, simpler: use interp-elab-loop which calls interp-seq
           (interp-elab-loop var-name n body 0 env channels trace))))

    ;; Elab parallel loop: same as elab-loop (conservative sequential)
    ((memq (car stmt) '(elab-par-loop parallel-loop))
     (let* ((var-name (cadr stmt))
            (n-expr (caddr stmt))
            (body (cadddr stmt))
            (n (eval-expr n-expr env channels)))
       (if (<= n 0)
           (list 'done env trace)
           (interp-elab-loop var-name n body 0 env channels trace))))

    ;; call-qualified as statement: (call-qualified "Module" "proc" arg1 ...)
    ;; Resolve to an unqualified (apply ...) so parameter modes (+/-/+-) work.
    ((eq? (car stmt) 'call-qualified)
     (let* ((mod-name (cadr stmt))
            (proc-name (caddr stmt))
            (raw-args (cdddr stmt))
            (full-name (string-append mod-name "." proc-name))
            ;; Try qualified, then unqualified
            (found-q (assoc full-name *proc-table*))
            (found-u (if (not found-q) (assoc proc-name *proc-table*) #f))
            (resolved-name (cond (found-q full-name) (found-u proc-name)
                                 (else #f))))
       (if resolved-name
           ;; Delegate to the (apply ...) statement handler
           (interp-stmt (cons 'apply (cons (list 'id (string->symbol resolved-name)) raw-args))
                        env channels trace)
           ;; Fall back to foreign registry (external procedures)
           (begin
             (call-or-foreign proc-name raw-args env channels)
             (list 'done env trace)))))

    ;; Replicated selection (single guard, treated as deterministic):
    ;; (repl-sel "i" (range lo hi) guard1 guard2 ...)
    ;; New format: repl-if
    ((memq (car stmt) '(repl-sel repl-if))
     (let* ((var-name (cadr stmt))
            (range-expr (caddr stmt))
            (template-guards (cdddr stmt))
            (lo (eval-expr (cadr range-expr) env channels))
            (hi (eval-expr (caddr range-expr) env channels))
            (expanded (repl-sel-expand var-name lo hi template-guards env channels)))
       (let ((result (interp-sel-det expanded env channels trace)))
         (cond
           ((eq? (car result) 'sel-done) (cons 'done (cdr result)))
           ((eq? (car result) 'sel-none)
            (if (eq? *call-context* 'proc)
                (list 'error
                      "no guard true in replicated sel (procedure = abort)")
                (cons 'done (cdr result))))
           (else result)))))

    ;; Replicated deterministic selection:
    ;; (repl-det-sel "i" (range lo hi) guard1 guard2 ...)
    ;; Expand: for each i in [lo..hi], instantiate all guards with i bound,
    ;; then run as a single det-sel over the collected guards.
    ((memq (car stmt) '(repl-det-sel))
     (let* ((var-name (cadr stmt))
            (range-expr (caddr stmt))
            (template-guards (cdddr stmt))
            (lo (eval-expr (cadr range-expr) env channels))
            (hi (eval-expr (caddr range-expr) env channels))
            (expanded (repl-sel-expand var-name lo hi template-guards env channels)))
       (let ((result (interp-sel-det expanded env channels trace)))
         (cond
           ((eq? (car result) 'sel-done) (cons 'done (cdr result)))
           ((eq? (car result) 'sel-none)
            (if (eq? *call-context* 'proc)
                (list 'error
                      "no guard true in replicated det-sel (procedure = abort)")
                (cons 'done (cdr result))))
           (else result)))))

    ;; Replicated nondeterministic selection:
    ;; (repl-nondet-sel "i" (range lo hi) guard1 guard2 ...)
    ;; New format: repl-nondet-if
    ((memq (car stmt) '(repl-nondet-sel repl-nondet-if))
     (let* ((var-name (cadr stmt))
            (range-expr (caddr stmt))
            (template-guards (cdddr stmt))
            (lo (eval-expr (cadr range-expr) env channels))
            (hi (eval-expr (caddr range-expr) env channels))
            (expanded (repl-sel-expand var-name lo hi template-guards env channels)))
       (let ((result (interp-sel-nd expanded env channels trace)))
         (cond
           ((eq? (car result) 'sel-done) (cons 'done (cdr result)))
           ((eq? (car result) 'sel-none)
            (if (eq? *call-context* 'proc)
                (list 'error
                      "no guard true in replicated nondet-sel (procedure = abort)")
                (cons 'done (cdr result))))
           (else result)))))

    ;; Eval wrapper: (eval expr) — evaluate expression for side effects.
    ;; The elaborator wraps call statements (like print(x)) in (eval ...).
    ;; If the inner expression is (apply (id print) arg), handle as print.
    ((eq? (node-tag stmt) 'eval)
     (let ((inner (cadr stmt)))
       (if (and (pair? inner) (eq? (node-tag inner) 'apply)
                (pair? (get-apply-callee inner))
                (eq? (node-tag (get-apply-callee inner)) 'id)
                (eq? (get-id-name (get-apply-callee inner)) 'print))
           ;; Delegate to print handler
           (interp-stmt (cons 'print (get-apply-args inner)) env channels trace)
           ;; General case: evaluate for side effects
           (begin (eval-expr inner env channels)
                  (list 'done env trace)))))

    (else
     (error (string-append "Unknown statement: "
                           (symbol->string (car stmt)))))))

;; Default value for a type: 0 if type includes 0, otherwise first(T).
(define (type-default ty)
  (cond
    ((not (pair? ty)) 0)
    ;; New format integer types
    ((eq? (car ty) 'integer)
     (let ((signed (caddr ty))
           (w (cadddr ty))
           (ranges (car (cddddr ty))))
       (cond
         ;; nat/int with ranges
         ((pair? ranges)
          (let ((lo (car ranges)) (hi (cadr ranges)))
            (if signed
                ;; int[lo..hi]: 0 if lo≤0≤hi, else lo
                (if (and (<= lo 0) (>= hi 0)) 0 lo)
                ;; nat: lo (nat lo ≥ 0: lo=0 → 0, lo>0 → first(T))
                lo)))
         ;; bits/sbits/unbounded: all include 0
         (else 0))))
    ((eq? (car ty) 'boolean) 0)            ; false
    ;; Enum types: default is first value (ordinal 0)
    ((eq? (car ty) 'enum-type) 0)
    ;; Record types: default is alist of field defaults (string keys)
    ((eq? (car ty) 'record-type)
     (let ((fields (cdr ty)))
       (map (lambda (f)
              (if (and (pair? f) (eq? (car f) 'field) (> (length f) 2))
                  (let ((fname (let ((n (cadr f)))
                                 (if (symbol? n) (symbol->string n) n))))
                    (cons fname (type-default (caddr f))))
                  (cons "?" 0)))
            fields)))
    ;; Named types: check if it's a registered record type
    ((eq? (car ty) 'named-type)
     (let ((layout (record-type-lookup (cadr ty))))
       (if layout
           ;; Create alist with zero-initialized fields
           (map (lambda (fw) (cons (car fw) 0)) layout)
           0)))
    ;; Qualified types: try the qualified name
    ((eq? (car ty) 'qualified-type)
     (if (> (length ty) 2)
         (let ((layout (record-type-lookup (caddr ty))))
           (if layout
               (map (lambda (fw) (cons (car fw) 0)) layout)
               0))
         0))
    ;; Identifier as type: (id name) — from parsed (not elaborated) code
    ;; Treat like named-type: look up in record-type registry
    ((eq? (car ty) 'id)
     (let ((layout (record-type-lookup (symbol->string (cadr ty)))))
       (if layout
           (map (lambda (fw) (cons (car fw) 0)) layout)
           0)))
    ;; Field access as type: (member-access (id Module) field)
    ;; Qualified type reference from parsed code
    ((eq? (car ty) 'member-access)
     (let* ((type-name (if (symbol? (caddr ty))
                           (symbol->string (caddr ty))
                           (caddr ty)))
            (layout (record-type-lookup type-name)))
       (if layout
           (map (lambda (fw) (cons (car fw) 0)) layout)
           0)))
    ;; Set types: default is empty set
    ((eq? (car ty) 'set-type) 0)
    ;; Open array: default is empty
    ((eq? (car ty) 'open-array-type) (list 'open-array 0 -1 '()))
    ;; Fixed-size array: vector-backed for O(1) access
    ;; New format: (array-type index-type elem-type)
    ((eq? (car ty) 'array-type)
     (let* ((idx-type (cadr ty))
            (elem-ty (caddr ty))
            ;; Extract lo/hi from index type
            ;; New format: index type is (integer #f #f W (lo hi)) or plain number
            (lo (cond
                 ((and (pair? idx-type)
                       (eq? (car idx-type) 'integer)
                       (pair? (car (cddddr idx-type))))
                  (car (car (cddddr idx-type))))
                 ((and (pair? idx-type)
                       (memq (car idx-type) '(subrange-type)))
                  (let ((v (cadr idx-type)))
                    (if (number? v) v 0)))
                 ((number? idx-type) idx-type)
                 (else 0)))
            (hi (cond
                 ((and (pair? idx-type)
                       (eq? (car idx-type) 'integer)
                       (pair? (car (cddddr idx-type))))
                  (cadr (car (cddddr idx-type))))
                 ((and (pair? idx-type)
                       (memq (car idx-type) '(subrange-type)))
                  (let ((v (caddr idx-type)))
                    (if (number? v) v 0)))
                 (else 0)))
            (size (if (and (number? lo) (number? hi)) (+ (- hi lo) 1) 0))
            (elem-default (type-default elem-ty)))
       (if (and (> size 0) (<= size *vec-array-max-size*))
           (make-vec-array size elem-default)
           (make-sparse-array elem-default))))
    (else 0)))

;; Build a loop continuation that properly wraps nested blocking ops.
;; When the inner k completes (sel-done/done), re-enter the loop.
;; When the inner k blocks again, wrap the new k in another loop-cont
;; so the loop context is not lost.
(define (make-loop-cont k body channels)
  (lambda args
    (let ((resumed (apply k args)))
      (cond
        ((eq? (car resumed) 'sel-done)
         (interp-loop body (cadr resumed) channels (caddr resumed)))
        ((eq? (car resumed) 'sel-none)
         (list 'done (cadr resumed) (caddr resumed)))
        ((eq? (car resumed) 'done)
         (interp-loop body (cadr resumed) channels (caddr resumed)))
        ((eq? (car resumed) 'blocked)
         ;; Nested block: wrap the new k in another loop-cont
         ;; so the loop context survives
         (let ((action2 (cadr resumed))
               (benv2 (caddr resumed))
               (k2 (cadddr resumed)))
           (list 'blocked action2 benv2
                 (make-loop-cont k2 body channels))))
        (else resumed)))))

;; Same as make-loop-cont but for non-selection loop bodies.
;; Pops scope to marker after done, then re-enters loop.
(define (make-loop-cont-nonsel k body marker channels)
  (lambda args
    (let ((resumed (apply k args)))
      (cond
        ((eq? (car resumed) 'done)
         (let ((popped (env-pop-to-marker (cadr resumed) marker)))
           (interp-loop body popped channels (caddr resumed))))
        ((eq? (car resumed) 'blocked)
         (let ((action2 (cadr resumed))
               (benv2 (caddr resumed))
               (k2 (cadddr resumed)))
           (list 'blocked action2 benv2
                 (make-loop-cont-nonsel k2 body marker channels))))
        (else resumed)))))

;; Substitute a variable name with a bare number in an S-expression tree.
;; Replaces (id sym) with the bare number val throughout.
(define (sexp-subst-var name val sexp)
  (cond
    ((not (pair? sexp)) sexp)
    ;; Match (id sym) where sym matches name → bare number
    ((and (eq? (car sexp) 'id)
          (pair? (cdr sexp))
          (symbol? (cadr sexp))
          (string=? (symbol->string (cadr sexp)) name))
     val)
    ;; Recurse into list structure
    (else (map (lambda (child) (sexp-subst-var name val child)) sexp))))

;; Expand replicated selection: for each i in [lo..hi], instantiate
;; each template guard with i substituted, return flat list of guards.
(define (repl-sel-expand var-name lo hi template-guards env channels)
  (let loop ((i lo) (acc '()))
    (if (> i hi)
        (reverse acc)
        (let ((new-guards
               (map (lambda (g) (sexp-subst-var var-name i g))
                    template-guards)))
          (loop (+ i 1) (append (reverse new-guards) acc))))))

;; ceiling-log2: smallest k such that 2^k >= n
(define (interp-ceiling-log2 n)
  (if (<= n 1) 0
      (let loop ((k 0) (p 1))
        (if (>= p n) k
            (loop (+ k 1) (* p 2))))))

;; Reduce helper: iterate i from 0 to count-1, accumulate op over body-expr
;; expr is (reduce-OP "i" count-expr body-expr)
(define (interp-reduce expr env channels op identity)
  (let* ((var-name (cadr expr))
         (count (eval-expr (caddr expr) env channels))
         (body-expr (cadddr expr)))
    (let loop ((i 0) (acc identity))
      (if (>= i count) acc
          (let ((scoped-env (env-set env var-name i)))
            (loop (+ i 1)
                  (op acc (eval-expr body-expr scoped-env channels))))))))

;; Sequential execution of a list of statements
(define (interp-seq stmts env channels trace)
  (if (null? stmts)
      (list 'done env trace)
      (let ((result (interp-stmt (car stmts) env channels trace)))
        (cond
          ((eq? (car result) 'done)
           (interp-seq (cdr stmts) (cadr result) channels (caddr result)))
          ;; sel-done from a det-sel/sel statement: treat like done
          ((eq? (car result) 'sel-done)
           (interp-seq (cdr stmts) (cadr result) channels (caddr result)))
          ((eq? (car result) 'blocked)
           ;; Return blocked with a continuation that resumes the rest
           (let ((action (cadr result))
                 (benv (caddr result))
                 (k (cadddr result)))
             (list 'blocked action benv
                   (make-seq-cont k (cdr stmts) channels))))
          (else result)))))

;; Build a seq continuation that properly handles nested blocking.
;; When the inner k completes (done or sel-done), continue the seq.
;; When the inner k blocks again, wrap the new k so the seq context
;; is preserved.
(define (make-seq-cont k remaining-stmts channels)
  (lambda args
    (let ((resumed (apply k args)))
      (cond
        ((eq? (car resumed) 'done)
         (interp-seq remaining-stmts (cadr resumed)
                     channels (caddr resumed)))
        ((eq? (car resumed) 'sel-done)
         (interp-seq remaining-stmts (cadr resumed)
                     channels (caddr resumed)))
        ((eq? (car resumed) 'blocked)
         (let ((action2 (cadr resumed))
               (benv2 (caddr resumed))
               (k2 (cadddr resumed)))
           (list 'blocked action2 benv2
                 (make-seq-cont k2 remaining-stmts channels))))
        (else resumed)))))


;; Concurrent parallel execution of a list of statements.
;; Each branch runs as a lightweight sub-sproc sharing the SAME env.
;; A mini scheduler matches send/recv between branches (intra-process
;; rendez-vous). When all complete: return (done env trace).
;; When all blocked with no internal match: propagate one external
;; block to the parent.
;;
;; Manual 12.8: Commas separate statements that execute in parallel.
;; Branches may be interleaved or run concurrently.
(define (interp-par branches env channels trace)
  (cond
   ((null? branches) (list 'done env trace))
   ((null? (cdr branches)) (interp-stmt (car branches) env channels trace))
   (else
    ;; Create a sub-sproc for each branch, sharing the same env.
    (let ((sub-procs
           (let build ((bs branches) (idx 0))
             (if (null? bs) '()
                 (cons (let ((sp (make-sproc
                                  (string-append "par-" (number->string idx))
                                  (car bs))))
                         (sproc-set-env! sp env)
                         sp)
                       (build (cdr bs) (+ idx 1)))))))
      (par-scheduler sub-procs channels trace 1000)))))

;; Mini-scheduler for intra-process parallel branches.
(define (par-scheduler procs channels trace max-steps)
  (let loop ((step 0))
    (if (>= step max-steps)
        (begin
          (display "WARNING: par step limit reached") (newline)
          (list 'done (sproc-env (car procs)) trace))
        (let ((any-stepped #f))
          ;; Phase 1: step all ready processes
          (for-each
           (lambda (p)
             (if (step-sproc! p channels)
                 (set! any-stepped #t)))
           procs)
          ;; Phase 2: try rendez-vous between branches
          (let ((rv (try-rendezvous! procs)))
            (cond
              ;; Progress — continue
              ((or any-stepped rv)
               (loop (+ step 1)))
              ;; All done?
              ((null? (filter (lambda (p)
                                (not (memq (sproc-status p) '(done error))))
                              procs))
               (list 'done (sproc-env (car procs)) trace))
              ;; No internal progress — propagate first external block
              (else
               (let ((blocked-p
                      (find (lambda (p) (eq? (sproc-status p) 'blocked))
                            procs)))
                 (if blocked-p
                     (let ((action (sproc-pending blocked-p))
                           (benv (sproc-env blocked-p))
                           (k (sproc-k blocked-p)))
                       (list 'blocked action benv
                             (make-par-cont k blocked-p procs
                                            channels trace)))
                     (list 'done (sproc-env (car procs)) trace))))))))))

;; Continuation wrapper for par: when the externally-blocked branch
;; resumes, update its sproc and re-enter the scheduler.
(define (make-par-cont k blocked-p procs channels trace)
  (lambda args
    (let ((resumed (apply k args)))
      (cond
        ((eq? (car resumed) 'done)
         (sproc-set-env! blocked-p (cadr resumed))
         (sproc-set-status! blocked-p 'done)
         (sproc-set-pending! blocked-p #f)
         (sproc-set-k! blocked-p #f)
         (par-scheduler procs channels trace 1000))
        ((eq? (car resumed) 'blocked)
         (sproc-set-env! blocked-p (caddr resumed))
         (sproc-set-pending! blocked-p (cadr resumed))
         (sproc-set-k! blocked-p (cadddr resumed))
         (sproc-set-status! blocked-p 'blocked)
         (par-scheduler procs channels trace 1000))
        (else resumed)))))


;; Selection: evaluate guards, execute body of a true guard.
;;
;; Two forms (FCSP semantics):
;;   Nondeterministic (:)  — if multiple guards true, pick first.
;;   Deterministic ([])    — guards must be mutually exclusive.
;;                           If >1 true, runtime error.
;;
;; We represent both as (sel guard1 guard2 ...) in the S-expression.
;; The elaborated form uses ':' (nondeterministic) unless explicitly
;; marked as deterministic.  For now we treat all selections as
;; nondeterministic (first-match) since that's strictly more
;; permissive; deterministic checking can be layered on.
;;
;; SCOPING: each branch body runs in a fresh scope.  Variables
;; declared inside a branch die at the branch boundary.
;;
;; Returns ('sel-done env trace) if a guard fired,
;;         ('sel-none env trace) if no guard true.

;; Expand replicated guard elements in a guard list.
;; (repl-det-guard "i" (range lo hi) (guard expr body))
;; (repl-nondet-guard "i" (range lo hi) (guard expr body))
;; Each is expanded to N plain guards with the loop var substituted.
(define (expand-repl-guards guards env channels)
  (let loop ((gs guards) (acc '()))
    (if (null? gs)
        (reverse acc)
        (let ((g (car gs)))
          (if (and (pair? g)
                   (memq (car g) '(repl-det-guard repl-nondet-guard
                                   repl-if repl-nondet-if)))
              ;; Expand: substitute var for each value in range
              (let* ((var-name (cadr g))
                     (range-expr (caddr g))
                     (template-guard (cadddr g))
                     (lo (eval-expr (cadr range-expr) env channels))
                     (hi (eval-expr (caddr range-expr) env channels))
                     (expanded
                      (let iloop ((i lo) (eacc '()))
                        (if (> i hi)
                            (reverse eacc)
                            (iloop (+ i 1)
                                   (cons (sexp-subst-var var-name i template-guard)
                                         eacc))))))
                (loop (cdr gs) (append (reverse expanded) acc)))
              ;; Plain guard or else-guard: keep as-is
              (loop (cdr gs) (cons g acc)))))))

(define (interp-sel guards env channels trace)
  (interp-sel-nd guards env channels trace))

;; Fisher-Yates shuffle: returns a new list in random order.
;; Uses the interp's LCG-based `random` function.
(define (shuffle-list lst)
  (let* ((vec (list->vector lst))
         (n (vector-length vec)))
    (let loop ((i (- n 1)))
      (if (<= i 0)
          (vector->list vec)
          (let ((j (random (+ i 1))))
            (let ((tmp (vector-ref vec i)))
              (vector-set! vec i (vector-ref vec j))
              (vector-set! vec j tmp))
            (loop (- i 1)))))))

;; Nondeterministic selection: evaluate guards in RANDOM order.
;; Collects all non-else guards, shuffles them, then picks the first
;; true guard. This exposes nondeterminism — different runs may pick
;; different guards when multiple are true simultaneously.
;; The else guard (if any) is evaluated LAST, after all shuffled guards.
(define (interp-sel-nd guards env channels trace)
  ;; Expand replicated guard elements before processing
  (let ((expanded-guards (expand-repl-guards guards env channels)))
  ;; Separate else-guard from normal guards
  (let* ((else-guard (let find ((gs expanded-guards))
                       (cond ((null? gs) #f)
                             ((memq (car (car gs)) '(else-guard else)) (car gs))
                             (else (find (cdr gs))))))
         (normal-guards (filter (lambda (g) (not (memq (car g) '(else-guard else))))
                                expanded-guards))
         ;; Shuffle normal guards for random evaluation order
         (shuffled (shuffle-list normal-guards)))
    ;; Evaluate shuffled guards, then else if no match
    (let loop ((gs shuffled))
      (if (null? gs)
          ;; No normal guard matched — try else
          (if else-guard
              (let* ((marker (env-scope-marker env))
                     (result (interp-seq (cdr else-guard) marker channels trace)))
                (if (eq? (car result) 'done)
                    (list 'sel-done (env-pop-to-marker (cadr result) marker)
                          (caddr result))
                    result))
              (list 'sel-none env trace))
          (let* ((g (car gs))
                 (gexpr (guard-expr g))
                 (guard-val (eval-expr gexpr env channels)))
            (if (not (= (guard-val->number guard-val) 0))
                ;; Guard true — execute body in a new scope
                (let* ((marker (env-scope-marker env))
                       (result (interp-seq (guard-body g) marker channels trace)))
                  (cond
                    ((eq? (car result) 'done)
                     (list 'sel-done (env-pop-to-marker (cadr result) marker)
                           (caddr result)))
                    (else result)))
                (loop (cdr gs)))))))))

;; Deterministic selection: exactly 0 or 1 guard must be true.
;; If >1 true, raise IMMEDIATE ERROR with guard details.
;; If 0 true and else-guard present, execute else branch.
;; If 0 true and no else, return sel-none.
;; Guard accessors: bare-pair format (EXPR BODY...).
;; (car g) is the guard expression, (cdr g) is the body.
(define (guard-expr g) (car g))
(define (guard-body g) (cdr g))

;; Coerce a guard value to a number for comparison.
;; The parser may emit Scheme booleans #t/#f as guard expressions.
(define (guard-val->number v)
  (cond ((eq? v #t) 1)
        ((eq? v #f) 0)
        ((number? v) v)
        (else (error (string-append "expected a number or boolean in guard, got: "
                                    (value->string v))))))

;; Check if a guard is an else-guard:
;;   (else-guard ...) OR (else ...) OR (#t ...)
(define (is-else-guard? g)
  (or (memq (car g) '(else-guard else))
      (eq? (car g) #t)
      (and (pair? (car g))
           (eq? (car (car g)) 'bool-lit)
           (let ((v (cadr (car g))))
             (or (eq? v #t) (eq? v 'true))))))

(define (interp-sel-det guards env channels trace)
  ;; Expand replicated guard elements before processing
  (let ((expanded-guards (expand-repl-guards guards env channels)))
  ;; Separate else-guards (including (guard #t ...)) from regular
  (let* ((regular (filter (lambda (g) (not (is-else-guard? g))) expanded-guards))
         (else-g (find is-else-guard? expanded-guards)))
    ;; Evaluate ALL regular guards
    (let eval-all ((gs regular) (idx 0) (true-list '()))
      (if (null? gs)
          ;; All guards evaluated — check count
          (let ((n-true (length true-list)))
            (cond
              ((= n-true 0)
               ;; No guard true — try else, or sel-none
               (if else-g
                   (let* ((marker (env-scope-marker env))
                          ;; Use guard-body accessor for both formats
                          (body (guard-body else-g))
                          (result (interp-seq body marker channels trace)))
                     (if (eq? (car result) 'done)
                         (list 'sel-done (env-pop-to-marker (cadr result) marker)
                               (caddr result))
                         result))
                   (list 'sel-none env trace)))
              ((= n-true 1)
               ;; Exactly 1 true — execute in new scope
               (let* ((entry (car true-list))
                      (g (cadr entry))
                      (marker (env-scope-marker env))
                      (result (interp-seq (guard-body g) marker channels trace)))
                 (cond
                   ((eq? (car result) 'done)
                    (list 'sel-done (env-pop-to-marker (cadr result) marker)
                          (caddr result)))
                   (else result))))
              (else
               ;; >1 true — PROGRAMMING ERROR
               (let ((msg (string-append
                           "Deterministic selection error: "
                           (number->string n-true)
                           " guards simultaneously true (guards #"
                           (apply string-append
                                  (map (lambda (entry)
                                         (string-append
                                          (number->string (car entry)) " "))
                                       (reverse true-list)))
                           "— must be mutually exclusive)")))
                 (list 'error msg)))))
          ;; Evaluate next guard
          ;; Evaluate next guard (cspc bare-pair or legacy tagged)
          (let* ((g (car gs))
                 (gexpr (guard-expr g))
                 (guard-val (eval-expr gexpr env channels))
                 (new-true (if (not (= (guard-val->number guard-val) 0))
                               (cons (list idx g) true-list)
                               true-list)))
            (eval-all (cdr gs) (+ idx 1) new-true)))))))

;; Loop: repeat body until all guards false (or forever if no guards)
;;
;; Tracing: set *interp-trace-loops* to #t before running to get
;; per-iteration diagnostics (step count, guard result, errors).
(define *interp-trace-loops* #f)

;; Simulation time: increments on each channel rendezvous.
;; Accessed by simtime() and time() built-in functions.
(define *interp-sim-time* 0)

(define (interp-loop body env channels trace)
  (define max-iters 10000000)
  (let loop ((env env) (trace trace) (iters 0))
    (if (>= iters max-iters)
        (begin
          (display (string-append "WARNING: loop iteration limit reached ("
                                  (number->string max-iters) ")")) (newline)
          (list 'done env trace))
        (cond
          ;; If body is a selection (either kind): use sel-done/sel-none
          ((and (pair? body) (or (memq (car body) '(sel nondet-if if))
                                 (memq (car body) '(det-sel))))
           (let ((result
                  (if (memq (car body) '(det-sel if))
                      (interp-sel-det (cdr body) env channels trace)
                      (interp-sel-nd (cdr body) env channels trace))))
             (if (and *interp-trace-loops* (= (modulo iters 1000) 0) (> iters 0))
                 (begin (display (string-append "[loop step " (number->string iters)
                                                " result=" (symbol->string (car result))
                                                "]")) (newline)))
             (cond
               ;; A guard fired — continue looping
               ((eq? (car result) 'sel-done)
                (loop (cadr result) (caddr result) (+ iters 1)))
               ;; No guard true — exit loop
               ((eq? (car result) 'sel-none)
                (if *interp-trace-loops*
                    (begin (display (string-append "[loop: no guard true after "
                                                   (number->string iters) " iters, yielding]"))
                           (newline)))
                 (list 'done (cadr result) (caddr result)))
               ;; Blocked — propagate with loop continuation
               ((eq? (car result) 'blocked)
                (let ((action (cadr result))
                      (benv (caddr result))
                      (k (cadddr result)))
                  (list 'blocked action benv
                        (make-loop-cont k body channels))))
               ;; Error — report iteration count and propagate
               ((eq? (car result) 'error)
                (display (string-append "[loop error at iter " (number->string iters)
                                        ": " (cadr result) "]")) (newline)
                result)
               (else result))))

          ;; If body is not a selection: repeat forever (until blocked)
          ;; Each iteration runs in a fresh scope (vars declared in body die)
          (else
           (let* ((marker (env-scope-marker env))
                  (result (interp-stmt body marker channels trace)))
             (cond
               ((eq? (car result) 'done)
                (let ((popped (env-pop-to-marker (cadr result) marker)))
                  (loop popped (caddr result) (+ iters 1))))
               ((eq? (car result) 'blocked)
                (let ((action (cadr result))
                      (benv (caddr result))
                      (k (cadddr result)))
                  (list 'blocked action benv
                        (make-loop-cont-nonsel k body marker channels))))
               ;; Error — report and propagate
               ((eq? (car result) 'error)
                (display (string-append "[loop error at iter " (number->string iters)
                                        ": " (cadr result) "]")) (newline)
                result)
               (else result))))))))

;; ====================================================================
;; 7. Channel operations
;; ====================================================================

(define (channel-find channels name)
  (let loop ((chs channels))
    (if (null? chs) #f
        (if (string=? (channel-name (car chs)) name)
            (car chs)
            (loop (cdr chs))))))

;; ====================================================================
;; 8. Multi-process scheduler with channel rendezvous
;; ====================================================================
;;
;; A simulation process is a record:
;;   (sproc name body env trace status pending k)
;; where:
;;   name    - string (e.g., "src", "dst")
;;   body    - the CHP statement (initial body, kept for re-init)
;;   env     - current environment (alist)
;;   trace   - list of events that have occurred
;;   status  - 'ready | 'blocked | 'done | 'error
;;   pending - if blocked: (send chan val) or (recv chan), else #f
;;   k       - continuation: a thunk that takes the input data (for recv,
;;             a value; for send, nothing) and returns the next interp result.
;;             If status is 'ready, k is the thunk to run next.
;;
;; The scheduler:
;;   1. Step every ready process (run k until it returns done/blocked/error).
;;   2. After all are blocked or done, look for matching sends/receives on
;;      the same channel and execute the rendezvous (transfer the value).
;;   3. If neither stepping nor rendezvous makes progress, declare deadlock.
;;
;; Channel rendezvous: a SEND on chan c with value v matches a RECV on the
;; same chan c. Both processes resume: sender's k receives no args, receiver's
;; k receives the value v. The transfer is logged in the trace.

(define (make-sproc name body)
  ;; Create a process. The initial k runs (interp-stmt body env channels '())
  ;; where env starts empty and channels is supplied by the scheduler.
  (list 'sproc name body (env-empty) '() 'ready #f #f))

(define (sproc-name p)    (list-ref p 1))
(define (sproc-body p)    (list-ref p 2))
(define (sproc-env p)     (list-ref p 3))
(define (sproc-trace p)   (list-ref p 4))
(define (sproc-status p)  (list-ref p 5))
(define (sproc-pending p) (list-ref p 6))
(define (sproc-k p)       (list-ref p 7))

(define (sproc-set-env!     p v) (list-set! p 3 v))
(define (sproc-set-trace!   p v) (list-set! p 4 v))
(define (sproc-set-status!  p v) (list-set! p 5 v))
(define (sproc-set-pending! p v) (list-set! p 6 v))
(define (sproc-set-k!       p v) (list-set! p 7 v))

;; mscheme list-set! polyfill
(define (list-set! lst i v)
  (if (= i 0)
      (set-car! lst v)
      (list-set! (cdr lst) (- i 1) v)))

;; mscheme filter polyfill (in case stdlib doesn't have it)
(define (filter pred lst)
  (cond
    ((null? lst) '())
    ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
    (else (filter pred (cdr lst)))))

;; Step a single process: run its k once. Update status/pending based on
;; the result.  Returns #t if the process made progress, #f otherwise.
(define (step-sproc! p channels)
  (cond
    ((eq? (sproc-status p) 'done) #f)
    ((eq? (sproc-status p) 'error) #f)
    ((eq? (sproc-status p) 'blocked) #f)  ; wait for rendezvous
    ((eq? (sproc-status p) 'ready)
     (let* ((thunk (sproc-k p))
            (result (if thunk (thunk) (interp-stmt (sproc-body p) (sproc-env p) channels '()))))
       (cond
         ;; Process completed
         ((eq? (car result) 'done)
          (sproc-set-env! p (cadr result))
          (sproc-set-trace! p (caddr result))
          (sproc-set-status! p 'done)
          (sproc-set-pending! p #f)
          (sproc-set-k! p #f)
          #t)
         ;; Process blocked on a send/recv
         ((eq? (car result) 'blocked)
          (let ((action (cadr result))
                (new-env (caddr result))
                (k (cadddr result)))
            (sproc-set-env! p new-env)
            (sproc-set-pending! p action)
            (sproc-set-k! p k)
            (sproc-set-status! p 'blocked)
            #t))
         ;; Process error
         ((eq? (car result) 'error)
          (display (string-append "[" (sproc-name p) "] ERROR: "
                                  (cadr result) "")) (newline)
          (sproc-set-status! p 'error)
          #t)
         (else #f))))
    (else #f)))

;; Try to match a pending send/recv pair on the same channel.
;; Returns #t if a rendezvous occurred, #f otherwise.
(define (try-rendezvous! procs)
  (let find-pair ((rest procs))
    (if (null? rest) #f
        (let ((p (car rest)))
          (if (and (eq? (sproc-status p) 'blocked)
                   (pair? (sproc-pending p)))
              (let ((action (sproc-pending p)))
                (cond
                  ;; This process wants to SEND — find matching RECV
                  ((eq? (car action) 'send)
                   (let ((chan (cadr action))
                         (val  (caddr action)))
                     (let find-recv ((others procs))
                       (if (null? others) (find-pair (cdr rest))
                           (let ((q (car others)))
                             (if (and (not (eq? q p))
                                      (eq? (sproc-status q) 'blocked)
                                      (pair? (sproc-pending q))
                                      (eq? (car (sproc-pending q)) 'recv)
                                      (string=? (cadr (sproc-pending q)) chan))
                                 ;; Match! Resume both processes.
                                 (begin
                                   (display (string-append "  ["
                                             (sproc-name p) "] " chan "!"
                                             (value->string val)
                                             " ── ["
                                             (sproc-name q) "] " chan "?"
                                             (value->string val) "")) (newline)
                                   ;; Resume sender (k expects new-env)
                                   (sproc-set-status! p 'ready)
                                   (let ((sender-k (sproc-k p)))
                                     (sproc-set-k! p
                                       (lambda () (sender-k (sproc-env p)))))
                                   (sproc-set-pending! p #f)
                                   ;; Resume receiver (k expects (new-env val))
                                   (sproc-set-status! q 'ready)
                                   (let ((recv-k (sproc-k q)))
                                     (sproc-set-k! q
                                       (lambda () (recv-k (sproc-env q) val))))
                                   (sproc-set-pending! q #f)
                                   (set! *interp-sim-time* (+ *interp-sim-time* 1))
                                   #t)
                                 (find-recv (cdr others))))))))
                  ;; This process wants to RECV — find matching SEND
                  ((eq? (car action) 'recv)
                   (let ((chan (cadr action)))
                     (let find-send ((others procs))
                       (if (null? others) (find-pair (cdr rest))
                           (let ((q (car others)))
                             (if (and (not (eq? q p))
                                      (eq? (sproc-status q) 'blocked)
                                      (pair? (sproc-pending q))
                                      (eq? (car (sproc-pending q)) 'send)
                                      (string=? (cadr (sproc-pending q)) chan))
                                 (begin
                                   (let ((val (caddr (sproc-pending q))))
                                     (display (string-append "  ["
                                               (sproc-name q) "] " chan "!"
                                               (value->string val)
                                               " ── ["
                                               (sproc-name p) "] " chan "?"
                                               (value->string val) "")) (newline)
                                     ;; Resume sender
                                     (sproc-set-status! q 'ready)
                                     (let ((sender-k (sproc-k q)))
                                       (sproc-set-k! q
                                         (lambda () (sender-k (sproc-env q)))))
                                     (sproc-set-pending! q #f)
                                     ;; Resume receiver
                                     (sproc-set-status! p 'ready)
                                     (let ((recv-k (sproc-k p)))
                                       (sproc-set-k! p
                                         (lambda () (recv-k (sproc-env p) val))))
                                     (sproc-set-pending! p #f)
                                     (set! *interp-sim-time* (+ *interp-sim-time* 1))
                                     #t))
                                 (find-send (cdr others))))))))
                  (else (find-pair (cdr rest)))))
              (find-pair (cdr rest)))))))

;; Top-level multi-process scheduler.
;; processes: list of sproc records (created with make-sproc)
;; max-steps: total bound on scheduler iterations
;; channels: shared channel registry (for probes); '() if unused
(define (run-multi-process processes max-steps)
  (display (string-append "=== Multi-process simulation: "
                          (number->string (length processes))
                          " processes ===")) (newline)
  (let loop ((step 0))
    (cond
      ((>= step max-steps)
       (display (string-append "Step limit reached ("
                               (number->string max-steps) ")")) (newline)
       processes)
      (else
       ;; Step each ready process one at a time.  Rebuild channel
       ;; state before each step so probes see current pending ops.
       (let ((any-stepped #f))
         (for-each
          (lambda (p)
            ;; Build fresh channel state from ALL processes' pending ops
            (let ((chan-state
                   (let cloop ((ps processes) (chs '()))
                     (if (null? ps) chs
                         (let* ((q (car ps))
                                (pend (sproc-pending q)))
                           (if (and pend (pair? pend)
                                    (or (eq? (car pend) 'send)
                                        (eq? (car pend) 'recv)))
                               (let* ((ch-name (cadr pend))
                                      (existing (channel-find chs ch-name)))
                                 (if existing
                                     (cloop (cdr ps) chs)
                                     (let ((ch (make-channel ch-name)))
                                       (channel-set-state! ch
                                         (if (eq? (car pend) 'send)
                                             (list 'pending-send
                                                   (if (> (length pend) 2) (caddr pend) 0))
                                             '(pending-recv)))
                                       (cloop (cdr ps) (cons ch chs)))))
                               (cloop (cdr ps) chs)))))))
              (if (step-sproc! p chan-state)
                  (set! any-stepped #t))))
          processes)
         ;; Phase 2: try to match pending channel ops
         (let ((rendezvoused (try-rendezvous! processes)))
           (cond
             ;; Made progress — continue
             ((or any-stepped rendezvoused)
              (loop (+ step 1)))
             ;; All done?
             ((null? (filter (lambda (p)
                               (and (not (eq? (sproc-status p) 'done))
                                    (not (eq? (sproc-status p) 'error))))
                             processes))
              (display "All processes completed.") (newline)
              processes)
             ;; Deadlock
             (else
              (display "DEADLOCK: no progress possible.") (newline)
              (for-each
               (lambda (p)
                 (let ((s (sproc-status p))
                       (pend (sproc-pending p)))
                   (display (string-append "  [" (sproc-name p) "] "
                            (symbol->string s)))
                   (if pend
                       (display (string-append " on "
                                (symbol->string (car pend)) " "
                                (cadr pend))))
                   (newline)))
               processes)
              processes))))))))

;; ====================================================================
;; 9. Multi-process design interpreter (from elaborated flat-designs)
;; ====================================================================
;;
;; Bridges the elaborated flat-design format (with subcells) to the
;; multi-process scheduler above.  The flow:
;;   1. Find top-level process (has subcells, not chp)
;;   2. Parse subcells: extract chan-decls and instances
;;   3. For each instance: find leaf process, build port→channel map,
;;      rename ports in CHP body, create sproc
;;   4. Run scheduler with parent port auto-acceptance

;; Rename port references in an S-expression tree.
;; mapping is alist of ("OldName" . "NewName").
;; (id sym) → (id new-sym) throughout the tree.
(define (rename-ports sexp mapping)
  (cond
    ((not (pair? sexp)) sexp)
    ((and (eq? (car sexp) 'id)
          (symbol? (cadr sexp)))
     (let ((m (assoc (symbol->string (cadr sexp)) mapping)))
       (if m (list 'id (string->symbol (cdr m))) sexp)))
    (else (map (lambda (x) (rename-ports x mapping)) sexp))))

;; Find the top-level process (the one with subcells instead of chp).
(define (find-proc-with-subcells procs)
  (let loop ((ps procs))
    (cond
      ((null? ps) #f)
      ((and (pair? (car ps)) (eq? (car (car ps)) 'process)
            (find-tagged-child (car ps) 'subcells))
       (car ps))
      (else (loop (cdr ps))))))

;; Find the leaf process matching an instance.
;; Strategy: first try (source-intf "ModName") to match by module name,
;; then fall back to port-signature matching.
(define (find-leaf-proc procs inst)
  (let* ((source-intf-node (find-tagged-child inst 'source-intf))
         (source-name (if source-intf-node (cadr source-intf-node) #f)))
    (if source-name
        ;; Match by source interface/module name
        (let loop ((ps procs))
          (cond
            ((null? ps)
             (error (string-append "No leaf process for instance: "
                                   (cadr inst) " (source: " source-name ")")))
            ((and (pair? (car ps)) (eq? (car (car ps)) 'process)
                  (string=? (cadr (car ps)) source-name)
                  (find-tagged-child (car ps) 'chp))
             (car ps))
            (else (loop (cdr ps)))))
        ;; Fallback: match by port signature
        (let* ((inst-ptype (caddr inst))
               (inst-ports (if (and (pair? inst-ptype)
                                    (eq? (car inst-ptype) 'process-type))
                               (cdr inst-ptype) '())))
          (let loop ((ps procs))
            (cond
              ((null? ps)
               (error (string-append "No leaf process for instance: "
                                     (cadr inst))))
              (else
               (let* ((proc (car ps))
                      (proc-ports-node (find-tagged-child proc 'ports))
                      (proc-ports (if proc-ports-node (cdr proc-ports-node) '()))
                      (proc-chp (find-tagged-child proc 'chp)))
                 (if (and proc-chp
                          (= (length proc-ports) (length inst-ports))
                          (ports-match? proc-ports inst-ports))
                     proc
                     (loop (cdr ps)))))))))))

;; Check if two port lists match (same names, same directions).
(define (ports-match? proc-ports inst-ports)
  (if (null? proc-ports) #t
      (let ((pp (car proc-ports))
            (ip (car inst-ports)))
        (and (pair? pp) (pair? ip)
             (eq? (car pp) 'port) (eq? (car ip) 'port)
             (string=? (cadr pp) (cadr ip))
             (eq? (caddr pp) (caddr ip))
             (ports-match? (cdr proc-ports) (cdr inst-ports))))))

;; Build port→channel rename mapping from leaf ports and instance bindings.
;; bindings map positionally to leaf ports.
(define (build-port-mapping leaf-ports bindings)
  ;; If bindings are named (named-binding "port" (id chan)),
  ;; match by name. If positional (id chan), match by order.
  (if (and (pair? bindings) (pair? (car bindings))
           (eq? (car (car bindings)) 'named-binding))
      ;; Named bindings: match by port name
      (let loop ((binds bindings) (acc '()))
        (if (null? binds) acc
            (let* ((b (car binds))
                   (port-name (cadr b))
                   (val (caddr b))
                   (chan-name (if (and (pair? val) (eq? (car val) 'id))
                                 (symbol->string (cadr val))
                                 (error "Unrecognized value in named-binding"))))
              (if (string=? port-name chan-name)
                  (loop (cdr binds) acc)
                  (loop (cdr binds) (cons (cons port-name chan-name) acc))))))
      ;; Positional bindings: match by order
      (let loop ((ports leaf-ports) (binds bindings) (acc '()))
        (if (or (null? ports) (null? binds))
            acc
            (let* ((port (car ports))
                   (port-name (cadr port))
                   (binding (car binds))
                   (chan-name (cond
                              ((and (pair? binding) (eq? (car binding) 'id))
                               (symbol->string (cadr binding)))
                              ((string? binding) binding)
                              (else (error "Unrecognized binding in subcells")))))
              (if (string=? port-name chan-name)
                  (loop (cdr ports) (cdr binds) acc)
                  (loop (cdr ports) (cdr binds)
                        (cons (cons port-name chan-name) acc))))))))

;; Check if a name is a parent port (not an internal channel).
(define (parent-port? name parent-port-names)
  (let loop ((ps parent-port-names))
    (cond
      ((null? ps) #f)
      ((string=? (car ps) name) #t)
      (else (loop (cdr ps))))))

;; Auto-accept sends/recvs on parent ports.
;; Parent output ports: silently accept the send.
;; Parent input ports: feed from input queues.
;; Returns #t if any progress was made.
(define (auto-accept-parent-ports! sprocs parent-port-names input-queues)
  (let ((progress #f))
    (for-each
     (lambda (p)
       (if (and (eq? (sproc-status p) 'blocked)
                (pair? (sproc-pending p)))
           (let ((action (sproc-pending p)))
             (cond
               ;; Send on parent output port → silently accept
               ((and (eq? (car action) 'send)
                     (parent-port? (cadr action) parent-port-names))
                (sproc-set-status! p 'ready)
                (let ((k (sproc-k p)))
                  (sproc-set-k! p (lambda () (k (sproc-env p)))))
                (sproc-set-pending! p #f)
                (set! progress #t))
               ;; Recv on parent input port → feed from queue
               ((and (eq? (car action) 'recv)
                     (parent-port? (cadr action) parent-port-names))
                (let ((queue-entry (assoc (cadr action) input-queues)))
                  (if (and queue-entry (pair? (cdr queue-entry)))
                      (let ((val (cadr queue-entry)))
                        (set-cdr! queue-entry (cddr queue-entry))
                        (sproc-set-status! p 'ready)
                        (let ((k (sproc-k p)))
                          (sproc-set-k! p (lambda () (k (sproc-env p) val))))
                        (sproc-set-pending! p #f)
                        (set! progress #t)))))))))
     sprocs)
    progress))

;; Multi-process scheduler with parent port handling.
;; essential-names: list of instance names that must complete for success.
(define (run-multi-scheduler sprocs parent-port-names essential-names
                             channel-inputs max-steps)
  (let ((input-queues (map (lambda (inp) (cons (car inp) (cdr inp)))
                           channel-inputs)))
    (let loop ((step 0))
      (cond
        ((>= step max-steps)
         (display (string-append "Step limit reached ("
                                 (number->string max-steps) ")")) (newline)
         sprocs)
        (else
         ;; Step each ready process with fresh channel state
         (let ((any-stepped #f))
           (for-each
            (lambda (p)
              (let ((chan-state
                     (let cloop ((ps sprocs) (chs '()))
                       (if (null? ps) chs
                           (let* ((q (car ps))
                                  (pend (sproc-pending q)))
                             (if (and pend (pair? pend)
                                      (or (eq? (car pend) 'send)
                                          (eq? (car pend) 'recv)))
                                 (let* ((ch-name (cadr pend))
                                        (existing (channel-find chs ch-name)))
                                   (if existing
                                       (cloop (cdr ps) chs)
                                       (let ((ch (make-channel ch-name)))
                                         (channel-set-state! ch
                                           (if (eq? (car pend) 'send)
                                               (list 'pending-send
                                                     (if (> (length pend) 2) (caddr pend) 0))
                                               '(pending-recv)))
                                         (cloop (cdr ps) (cons ch chs)))))
                                 (cloop (cdr ps) chs)))))))
                (if (step-sproc! p chan-state)
                    (set! any-stepped #t))))
            sprocs)
           ;; Phase 2: auto-accept parent port operations
           (let ((parent-progress
                  (auto-accept-parent-ports! sprocs parent-port-names
                                             input-queues)))
             ;; Phase 3: try rendezvous
             (let ((rv (try-rendezvous! sprocs)))
               (cond
                 ;; Made progress — continue
                 ((or any-stepped parent-progress rv)
                  (loop (+ step 1)))
                 ;; All essential processes done?
                 ((let check ((names essential-names))
                    (if (null? names) #t
                        (let ((sp (let find ((ss sprocs))
                                    (cond ((null? ss) #f)
                                          ((string=? (sproc-name (car ss))
                                                     (car names))
                                           (car ss))
                                          (else (find (cdr ss)))))))
                          (and sp
                               (or (eq? (sproc-status sp) 'done)
                                   (eq? (sproc-status sp) 'error))
                               (check (cdr names))))))
                  sprocs)
                 ;; True deadlock
                 (else
                  (display "DEADLOCK: no progress possible.") (newline)
                  (for-each
                   (lambda (p)
                     (if (not (eq? (sproc-status p) 'done))
                         (begin
                           (display (string-append "  [" (sproc-name p) "] "
                                    (symbol->string (sproc-status p))))
                           (if (sproc-pending p)
                               (display (string-append " on "
                                        (symbol->string (car (sproc-pending p)))
                                        " " (cadr (sproc-pending p)))))
                           (newline))))
                   sprocs)
                  sprocs))))))))))

;; Main entry point for multi-process designs.
(define (run-design-multi-process design channel-inputs max-steps)
  (let* ((procs (parse-flat-design design))
         (top-proc (find-proc-with-subcells procs))
         (top-ports-node (find-tagged-child top-proc 'ports))
         (top-ports (if top-ports-node (cdr top-ports-node) '()))
         (subcells-node (find-tagged-child top-proc 'subcells))
         (subcells-items (cdr subcells-node))
         ;; Separate chan-decls from instances
         (chan-decls (filter (lambda (x) (and (pair? x) (eq? (car x) 'chan-decl)))
                            subcells-items))
         (instances (filter (lambda (x) (and (pair? x) (eq? (car x) 'instance)))
                            subcells-items))
         ;; Parent port names (for auto-accept)
         (parent-port-names (map cadr top-ports))
         ;; Internal channel names
         (chan-names (map cadr chan-decls)))
    ;; Build sprocs from instances
    (let ((sprocs
           (map
            (lambda (inst)
              (let* ((inst-name (cadr inst))
                     ;; Find the leaf process with matching ports
                     (leaf-proc (find-leaf-proc procs inst))
                     (leaf-ports-node (find-tagged-child leaf-proc 'ports))
                     (leaf-ports (if leaf-ports-node (cdr leaf-ports-node) '()))
                     (leaf-chp-node (find-tagged-child leaf-proc 'chp))
                     (leaf-chp (if leaf-chp-node
                                   (let ((ch (cdr leaf-chp-node)))
                                     (if (= (length ch) 1) (car ch)
                                         (cons 'sequence ch)))
                                   (error (string-append
                                           "No CHP body for " inst-name))))
                     ;; Build port→channel rename mapping
                     (bindings-clause (find-tagged-child inst 'bindings))
                     (bindings (if bindings-clause (cdr bindings-clause) '()))
                     (mapping (build-port-mapping leaf-ports bindings))
                     ;; Rename ports in the CHP body
                     (renamed-chp (rename-ports leaf-chp mapping)))
                (make-sproc inst-name renamed-chp)))
            instances))
          ;; Essential processes: those that bind to parent ports
          (essential-names
           (let loop ((insts instances) (acc '()))
             (if (null? insts) acc
                 (let* ((inst (car insts))
                        (bindings-clause (find-tagged-child inst 'bindings))
                        (bindings (if bindings-clause (cdr bindings-clause) '()))
                        (has-parent
                         (let bloop ((bs bindings))
                           (cond
                             ((null? bs) #f)
                             ((and (pair? (car bs)) (eq? (car (car bs)) 'id)
                                   (parent-port? (symbol->string (cadr (car bs)))
                                                 parent-port-names))
                              #t)
                             (else (bloop (cdr bs)))))))
                   (loop (cdr insts)
                         (if has-parent
                             (cons (cadr inst) acc)
                             acc)))))))
      (display (string-append "=== Multi-process: "
                              (number->string (length sprocs))
                              " processes, "
                              (number->string (length chan-names))
                              " channels ===")) (newline)
      (for-each
       (lambda (sp)
         (display (string-append "  [" (sproc-name sp) "]")) (newline))
       sprocs)
      (run-multi-scheduler sprocs parent-port-names essential-names
                            channel-inputs max-steps))))

;; ====================================================================
;; 10. Simple single-process executor (for testing)
;; ====================================================================

;; Execute a process with external channel stubs.
;; channel-inputs: alist of (port-name . values-to-feed)
;; max-steps: maximum number of send/recv operations
;; Returns: (trace trace-list env final-env)

;; Elab loop helper: iterate i from `start` to `n-1`, executing body
;; with var-name bound to i.  Uses interp-stmt + recursive call so
;; that blocked operations properly resume the remaining iterations.
(define (interp-elab-loop var-name n body start env channels trace)
  (if (>= start n)
      (list 'done env trace)
      (let* ((scoped-env (env-set env var-name start))
             (result (interp-stmt body scoped-env channels trace)))
        (cond
          ((eq? (car result) 'done)
           (interp-elab-loop var-name n body (+ start 1)
                             (cadr result) channels (caddr result)))
          ((eq? (car result) 'blocked)
           (let ((action (cadr result))
                 (benv (caddr result))
                 (k (cadddr result)))
             (list 'blocked action benv
                   (make-elab-loop-cont k var-name n body start channels))))
          (else result)))))

;; Continuation wrapper for interp-elab-loop — preserves loop context
;; across nested blocking operations (same pattern as make-loop-cont).
(define (make-elab-loop-cont k var-name n body start channels)
  (lambda args
    (let ((resumed (apply k args)))
      (cond
        ((eq? (car resumed) 'done)
         (interp-elab-loop var-name n body (+ start 1)
                           (cadr resumed) channels (caddr resumed)))
        ((eq? (car resumed) 'blocked)
         (let ((a2 (cadr resumed))
               (e2 (caddr resumed))
               (k2 (cadddr resumed)))
           (list 'blocked a2 e2
                 (make-elab-loop-cont k2 var-name n body start channels))))
        (else resumed)))))

(define (run-single-process design channel-inputs max-steps . opt-strap-bindings)
  (let* ((proc (find (lambda (x) (and (pair? x) (eq? (car x) 'process)))
                     (cdr design)))  ; first (process ...) in flat-design
         (proc-name (cadr proc))
         (proc-type (caddr proc))
         ;; Find 'ports and 'chp nodes by tag (position varies when
         ;; process-type is present in the elaborated output).
         (ports-node (find-tagged-child proc 'ports))
         (chp-node   (find-tagged-child proc 'chp))
         (ports (if ports-node (cdr ports-node) '()))
         ;; CHP body: if the chp node has multiple children (e.g.,
         ;; proc/task-defs followed by a chp-block), wrap them in a seq.
         ;; Single child: use it directly.
         (chp   (if chp-node
                    (let ((children (cdr chp-node)))
                      (if (= (length children) 1)
                          (car children)
                          (cons 'sequence children)))
                    (error "run-single-process: no (chp ...) in process")))
         (env (env-empty))
         (channels '())
         (strap-bindings (if (pair? opt-strap-bindings) (car opt-strap-bindings) '()))
         (inputs (map (lambda (inp) (cons (car inp) (cdr inp)))
                      channel-inputs)))

    ;; Scan design for represents-type declarations (for rep/abstract/decode)
    (register-repr-types-from-sexp! design)

    ;; Scan design for external procedure declarations (FFI)
    (register-foreign-from-sexp! design)

    ;; Set up channels (skip strap ports — they are constants, not channels)
    (for-each
     (lambda (port)
       (if (and (pair? port) (not (eq? (car port) 'strap-port)))
           (set! channels (cons (make-channel (cadr port)) channels))))
     ports)

    ;; Bind strap ports to their constant values from parent-side bindings
    (for-each
     (lambda (port)
       (if (and (pair? port) (eq? (car port) 'strap-port))
           (let* ((strap-name (cadr port))
                  (binding (assoc strap-name strap-bindings))
                  (val (if binding (cdr binding) 0)))
             (set! env (env-set env strap-name val)))))
     ports)

    ;; Pre-load input channels with data queues
    (for-each
     (lambda (inp)
       (let ((ch (channel-find channels (car inp))))
         (if ch (channel-set-state! ch (list 'input-queue (cdr inp))))))
     inputs)

    ;; Main execution loop: run statement, handle blocked ops, repeat
    (define (exec-loop result steps)
      (if (>= steps max-steps)
          (begin
            (display (string-append proc-name ": step limit ("
                                    (number->string max-steps) ")")) (newline)
            result)
          (cond
            ;; Done — process completed
            ((eq? (car result) 'done)
             result)

            ;; Blocked on send — auto-accept (external environment)
            ((and (eq? (car result) 'blocked)
                  (eq? (car (cadr result)) 'send))
             (let* ((action (cadr result))
                    (benv (caddr result))
                    (k (cadddr result))
                    (port-name (cadr action))
                    (val (caddr action)))
               (display (string-append "  " port-name "!"
                                       (value->string val) "")) (newline)
               ;; Resume: k expects (new-env)
               (exec-loop (k benv) (+ steps 1))))

            ;; Blocked on receive — feed from input queue
            ((and (eq? (car result) 'blocked)
                  (eq? (car (cadr result)) 'recv))
             (let* ((action (cadr result))
                    (benv (caddr result))
                    (k (cadddr result))
                    (port-name (cadr action))
                    (ch (channel-find channels port-name)))
               (if (and ch (pair? (channel-state ch))
                        (eq? (car (channel-state ch)) 'input-queue)
                        (pair? (cadr (channel-state ch))))
                   (let* ((queue (cadr (channel-state ch)))
                          (val (car queue))
                          (rest (cdr queue)))
                     (channel-set-state! ch
                       (if (null? rest) 'empty
                           (list 'input-queue rest)))
                     (display (string-append "  " port-name "?"
                                             (value->string val) "")) (newline)
                     ;; Resume: k expects (new-env val)
                     (exec-loop (k benv val) (+ steps 1)))
                   (begin
                     (display (string-append "  " port-name
                                             "? — no more input data")) (newline)
                     result))))

            ;; Error
            ((eq? (car result) 'error)
             (display (string-append "ERROR: " (cadr result))) (newline)
             result)

            (else
             (error (string-append "Unexpected result status '"
                                   (if (pair? result)
                                       (symbol->string (car result))
                                       "#<not-pair>")
                                   "' at step " (number->string steps)))))))

    ;; Start execution
    (let ((initial-result (interp-stmt chp env channels '())))
      (exec-loop initial-result 0))))

;; ====================================================================
;; 11. Top-level interface
;; ====================================================================

(define (parse-flat-design sexp)
  ;; (flat-design items ...) — extract only process definitions.
  ;; The flat-design may also contain const-def, type-def, func-def
  ;; nodes which are consumed by register-flat-design-defs!.
  (if (and (pair? sexp) (eq? (car sexp) 'flat-design))
      (let loop ((items (cdr sexp)) (procs '()))
        (if (null? items) (reverse procs)
            (let ((item (car items)))
              (if (and (pair? item) (eq? (car item) 'process))
                  (loop (cdr items) (cons item procs))
                  (loop (cdr items) procs)))))
      (error "Expected (flat-design ...)")))

;; Scan a parsed S-expression (cast3-file or flat-design) for type-defs
;; and register any record types found.
(define (register-types-from-sexp! sexp)
  (if (pair? sexp)
      (begin
        (if (and (pair? sexp) (eq? (car sexp) 'type-def)
                 (> (length sexp) 2) (string? (cadr sexp))
                 (pair? (caddr sexp)) (eq? (car (caddr sexp)) 'record-type))
            (register-record-from-type-def (cadr sexp) (caddr sexp)))
        (for-each (lambda (child)
                    (if (pair? child)
                        (register-types-from-sexp! child)))
                  (cdr sexp)))))

;; ====================================================================
;; Cross-module procedure import: load func-defs from imported modules
;; ====================================================================
;; When a process (e.g., MipsSeq) calls procedures defined in another
;; module (e.g., MipsExecute.decode_and_execute), those procedures must
;; be registered in *proc-table* before execution begins.
;;
;; This function scans the root parsed S-expression for import/from-import
;; declarations, finds and parses the imported .cast3 files, and registers
;; their func-def nodes in *proc-table* under both short and qualified names.

(define *interp-loaded-modules* '())  ;; cycle/duplicate detection
(define *interp-constants-ht* (make-string-hash-table 256))
(define *interp-constants* '())       ;; legacy alist (kept for iteration)

;; O(1) constant lookup — returns *env-not-found* sentinel if not found
(define (interp-constant-lookup name)
  (let ((v (*interp-constants-ht* 'retrieve name)))
    (if (eq? v '*hash-table-search-failed*) *env-not-found* v)))

;; Add/update a constant (updates both ht and alist).
;; Uses update-entry! to overwrite existing entries — this is critical
;; because enum ordinals get registered first, then represents-type
;; encoding values must overwrite them.
(define (interp-constant-set! name val)
  (*interp-constants-ht* 'update-entry! name val)
  (set! *interp-constants* (cons (cons name val) *interp-constants*)))

;; Extract a string name from an import target, which may be:
;;   "Name"  or  (id Name)
(define (import-target-name x)
  (cond ((string? x) x)
        ((and (pair? x) (eq? (car x) 'id) (symbol? (cadr x)))
         (symbol->string (cadr x)))
        (else #f)))

;; Extract func-def nodes from a parsed S-expression tree and
;; register them in the procedure table.  Walks the entire tree.
(define (register-func-defs-from-parsed! sexp)
  (cond
    ((not (pair? sexp)) '())
    ((eq? (car sexp) 'func-def)
     (let* ((name (cadr sexp))
            (formals-node (caddr sexp))
            (params (if (and (pair? formals-node) (eq? (car formals-node) 'formals))
                        (cdr formals-node) '()))
            (body (last-elem (cdr sexp))))
       (proc-table-add! name params body)))
    (else
     (for-each (lambda (child)
                 (if (pair? child) (register-func-defs-from-parsed! child)))
               sexp))))

(define (register-imported-procs! root-sexp)
  ;; Walk the cast3-file for modules/interfaces with imports, and interface-inst.
  ;; Also register func-defs and constants from the root file itself.
  (if (and (pair? root-sexp) (eq? (car root-sexp) 'cast3-file))
      (begin
        ;; Register record types from the root file (for pack/unpack).
        (register-types-from-sexp! root-sexp)
        ;; Then: process imports and instantiations
        (for-each
         (lambda (decl)
           (if (pair? decl)
               (cond
                 ((or (eq? (car decl) 'module)
                      (eq? (car decl) 'interface))
                  (for-each
                   (lambda (item)
                     (if (pair? item)
                         (let ((tag (car item)))
                           (cond
                             ((eq? tag 'import)
                              (let ((mod-name (import-target-name (cadr item))))
                                (if mod-name (load-module-procs! mod-name mod-name))))
                             ((eq? tag 'from-import)
                              (let ((mod-name (import-target-name (cadr item))))
                                (if mod-name (load-module-procs! mod-name mod-name))))))))
                   (cddr decl)))
               ;; interface-inst: generic instantiation
               ;; (interface-inst "Name" (instantiated-type (id Gen) (actuals ...)))
               ((eq? (car decl) 'interface-inst)
                (let* ((inst-name (cadr decl))
                       (inst-type (caddr decl))
                       (gen-name (if (and (pair? inst-type)
                                          (eq? (car inst-type) 'instantiated-type)
                                          (pair? (cadr inst-type)))
                                     (import-target-name (cadr inst-type))
                                     #f))
                       ;; Extract actuals: (actuals 32 ...)
                       (actuals-node (if (and gen-name (pair? inst-type))
                                         (find (lambda (x) (and (pair? x)
                                                                 (eq? (car x) 'actuals)))
                                               (cdr inst-type))
                                         #f))
                       (actual-vals (if actuals-node
                                        (map eval-const-expr (cdr actuals-node))
                                        '())))
                  (if gen-name
                      ;; Bind generic params as constants before loading
                      (begin
                        (bind-generic-params! gen-name actual-vals)
                        (load-module-procs! gen-name inst-name))))))))
       (cdr root-sexp)))))

;; Bind generic parameters as constants.
;; Finds the generic definition, extracts param names, and binds actual values.
(define (bind-generic-params! gen-name actual-vals)
  (let ((path (find-source-file gen-name)))
    (if path
        (let ((sexp (parse-cast3-file path)))
          (if sexp
              ;; Find generic-interface or generic-module with params
              (for-each
               (lambda (decl)
                 (if (and (pair? decl)
                          (or (eq? (car decl) 'generic-interface)
                              (eq? (car decl) 'generic-module)))
                     (let ((params-node (find (lambda (x)
                                                (and (pair? x) (eq? (car x) 'params)))
                                              (cdr decl))))
                       (if params-node
                           (let ploop ((ps (cdr params-node)) (vs actual-vals))
                             (if (and (not (null? ps)) (not (null? vs)))
                                 (let* ((p (car ps))
                                        (pname (if (and (pair? p)
                                                        (or (eq? (car p) 'param-nat)
                                                            (eq? (car p) 'param)))
                                                   (cadr p) #f)))
                                   (if (and pname (car vs))
                                       (interp-constant-set! pname (car vs)))
                                   (ploop (cdr ps) (cdr vs)))))))))
               (cdr sexp)))))))

(define (load-module-procs! mod-name qual-prefix)
  ;; Skip if already loaded
  (if (member mod-name *interp-loaded-modules*)
      #t
      (begin
        (set! *interp-loaded-modules* (cons mod-name *interp-loaded-modules*))
        (let ((path (find-source-file mod-name)))
          (if path
              (let ((sexp (parse-cast3-file path)))
                (if sexp
                    (begin
                      ;; Recursively load this module's imports first
                      (register-imported-procs! sexp)
                      ;; Register types from this file
                      (register-types-from-sexp! sexp)
                      (register-repr-types-from-sexp! sexp)
                      ;; Extract and register func-defs from module sections
                      (extract-and-register-funcs! sexp qual-prefix)))))))))

;; Evaluate a simple constant expression from a parsed const-def.
;; Handles: plain numbers, (- a b), (** a b), (* a b),
;; (+ a b), (<< a b), (| a b), (id name).
(define (eval-const-expr expr)
  (cond
    ((number? expr) expr)
    ((not (pair? expr)) #f)
    ((eq? (car expr) '-)
     (let ((a (eval-const-expr (cadr expr)))
           (b (if (null? (cddr expr)) #f (eval-const-expr (caddr expr)))))
       (if b (if (and a b) (- a b) #f)
             (if a (- a) #f))))
    ((eq? (car expr) '+)
     (let ((a (eval-const-expr (cadr expr)))
           (b (eval-const-expr (caddr expr))))
       (if (and a b) (+ a b) #f)))
    ((eq? (car expr) '*)
     (let ((a (eval-const-expr (cadr expr)))
           (b (eval-const-expr (caddr expr))))
       (if (and a b) (* a b) #f)))
    ((eq? (car expr) '**)
     (let ((a (eval-const-expr (cadr expr)))
           (b (eval-const-expr (caddr expr))))
       (if (and a b) (expt a b) #f)))
    ((eq? (car expr) '<<)
     (let ((a (eval-const-expr (cadr expr)))
           (b (eval-const-expr (caddr expr))))
       (if (and a b) (arithmetic-shift a b) #f)))
    ((eq? (car expr) '|)
     (let ((a (eval-const-expr (cadr expr)))
           (b (eval-const-expr (caddr expr))))
       (if (and a b) (bitwise-ior a b) #f)))
    ((eq? (car expr) 'id)
     (let ((v (interp-constant-lookup (symbol->string (cadr expr)))))
       (if (eq? v *env-not-found*) #f v)))
    ;; set-literal: (set-literal type-expr "member1" "member2" ...)
    ;; Evaluate to a bitmask: (1 << val1) | (1 << val2) | ...
    ((eq? (car expr) 'set-literal)
     (let sloop ((names (cddr expr)) (mask 0))
       (if (null? names) mask
           (let* ((raw (if (string? (car names))
                           (interp-constant-lookup (car names))
                           (eval-const-expr (car names))))
                  (val (if (eq? raw *env-not-found*) #f raw)))
             (if val (sloop (cdr names)
                            (bitwise-ior mask (arithmetic-shift 1 val)))
                 #f)))))  ;; if any member can't be resolved, fail
    (else #f)))

(define (extract-and-register-funcs! sexp qual-prefix)
  ;; Recursively walk the S-expression tree for func-def, const-def,
  ;; and represents-type nodes. Register them in *proc-table* and
  ;; *interp-constants* respectively.
  (define (walk node)
    (if (pair? node)
        (begin
          (cond
            ;; func-def: register procedure
            ((eq? (car node) 'func-def)
             (let* ((name (cadr node))
                    (formals-node (caddr node))
                    (body (car (cddddr node)))
                    (params (if (and (pair? formals-node)
                                     (eq? (car formals-node) 'formals))
                                (cdr formals-node) '()))
                    (qual-name (string-append qual-prefix "." name)))
               (proc-table-add! qual-name params body)
               (proc-table-add! name params body)))
            ;; const-def/const: register constant
            ((memq (car node) '(const-def const))
             (let* ((raw-name (cadr node))
                    (name (if (and (pair? raw-name) (eq? (car raw-name) 'id))
                              (let ((n (cadr raw-name)))
                                (if (symbol? n) (symbol->string n) n))
                              raw-name))
                    (val (eval-const-expr (caddr node))))
               (if val
                   (begin
                     (interp-constant-set! name val)
                     (interp-constant-set! (string-append qual-prefix "." name) val)))))
            ;; type-def with represents-type: extract encoding values
            ((and (eq? (car node) 'type-def)
                  (>= (length node) 3)
                  (pair? (caddr node))
                  (eq? (car (caddr node)) 'represents-type))
             (let* ((ty (caddr node))
                    (enc (find (lambda (x)
                                 (and (pair? x)
                                      (eq? (car x) 'encoding-explicit)))
                               (cdr ty))))
               (if enc
                   (for-each
                    (lambda (entry)
                      (if (and (pair? entry)
                               (string? (car entry))
                               (number? (cadr entry)))
                          (interp-constant-set! (car entry) (cadr entry))))
                    (cdr enc)))))
            ;; type-def with enum-type: register qualified names (T.value)
            ((and (eq? (car node) 'type-def)
                  (>= (length node) 3)
                  (pair? (caddr node))
                  (eq? (car (caddr node)) 'enum-type))
             (let ((type-name (cadr node)))
               (let eloop ((names (cdr (caddr node))) (idx 0))
                 (if (not (null? names))
                     (begin
                       (if (string? (car names))
                           (interp-constant-set!
                            (string-append type-name "." (car names)) idx))
                       (eloop (cdr names) (+ idx 1)))))))
            (else #f))
          ;; Recurse into children
          (for-each (lambda (child) (walk child)) (cdr node)))))
  (walk sexp))

;; ====================================================================
;; Register const-defs, type-defs, and func-defs from the flat-design.
;; These are emitted by the elaborator for self-contained designs.
;; ====================================================================
(define (register-flat-design-defs! design)
  (if (and (pair? design) (eq? (car design) 'flat-design))
      (for-each
       (lambda (item)
         (if (pair? item)
             (case (car item)
               ;; const-def: register as interpreter constant
               ((const-def)
                (let ((name (cadr item))
                      (val  (caddr item)))
                  (if (and (string? name) (number? val))
                      (interp-constant-set! name val))))
               ;; type-def with record-type: register field layout
               ((type-def)
                (let ((name (cadr item))
                      (texpr (if (> (length item) 2) (caddr item) #f)))
                  (if texpr
                      (begin
                        (if (and (pair? texpr)
                                 (eq? (car texpr) 'record-type))
                            (register-record-from-type-def name texpr))
                        ;; enum-type: register qualified names (T.value)
                        (if (and (pair? texpr)
                                 (eq? (car texpr) 'enum-type))
                            (let eloop ((names (cdr texpr)) (idx 0))
                              (if (not (null? names))
                                  (begin
                                    (if (string? (car names))
                                        (interp-constant-set!
                                         (string-append name "." (car names)) idx))
                                    (eloop (cdr names) (+ idx 1))))))
                        ;; represents-type with encoding-explicit
                        (if (and (pair? texpr)
                                 (eq? (car texpr) 'represents-type)
                                 (> (length texpr) 2)
                                 (pair? (caddr texpr))
                                 (eq? (car (caddr texpr)) 'encoding-explicit))
                            (for-each
                             (lambda (entry)
                               (if (and (pair? entry)
                                        (string? (car entry))
                                        (> (length entry) 1)
                                        (number? (cadr entry)))
                                   (interp-constant-set! (car entry) (cadr entry))))
                             (cdr (caddr texpr))))
                        ;; Type alias: register in *type-alias-env*
                        (if (not (and (pair? texpr)
                                      (memq (car texpr)
                                            '(record-type enum-type represents-type
                                              process-type))))
                            (type-alias-register! name texpr))))))
               ;; func-def: register in proc-table
               ((func-def)
                (let ((fname (cadr item))
                      (formals (caddr item))
                      (ret-type (cadddr item))
                      (body (if (> (length item) 4) (car (cddddr item)) '(skip))))
                  (if (not (proc-table-lookup fname))
                      (let ((formal-list
                             (if (and (pair? formals)
                                      (eq? (car formals) 'formals))
                                 (cdr formals) '())))
                        (proc-table-add! fname formal-list body)))))
               (else #f))))
       (cdr design))))

(define (interp-design design channel-inputs max-steps)
  (display "=== CHP-3 Interpreter ===") (newline)
  ;; Reset per-run counters. Do NOT reset *record-type-registry*,
  ;; *interp-loaded-modules*, *interp-constants*, or *proc-table* —
  ;; these are populated by register-imported-procs! before interp-design.
  (set! *interp-sim-time* 0)
  (set! *var-type-env* '())
  ;; Register const-defs, type-defs, and func-defs from the flat-design
  (register-flat-design-defs! design)
  (register-types-from-sexp! design)
  (let ((procs (parse-flat-design design)))
    (for-each
     (lambda (proc-def)
       (let ((name (cadr proc-def)))
         (display (string-append "Process: " name)) (newline)))
     procs)
    ;; Dispatch: if top-level process has subcells, run multi-process
    (let ((top (find-proc-with-subcells procs)))
      (if top
          (run-design-multi-process design channel-inputs max-steps)
          (run-single-process design channel-inputs max-steps)))))

;; Convenience: run buffer with specific inputs
(define (test-buffer inputs)
  (let ((design
         '(flat-design
           (process "Buffer" "T"
            (ports
             (port "L" - (integer #f #f 8 (0 255)))
             (port "R" + (integer #f #f 8 (0 255))))
            (chp
             (loop
              (seq
               (var-decl "x" (integer #f #f 8 (0 255)))
               (recv (id L) (id x))
               (send (id R) (id x)))))))))
    (interp-design design (list (cons "L" inputs)) 100)))

;; Convenience: run counter for N outputs
(define (test-counter n)
  (let ((design
         '(flat-design
           (process "Counter" "T"
            (ports
             (port "Count" + (integer #f #f 7 (0 99))))
            (chp
             (seq
              (var-decl-init "n" (integer #f #f 7 (0 99)) 0)
              (loop
               (seq
                (send (id Count) (id n))
                (sel
                 (guard (< (id n) 99)
                  (assign (id n)
                   (+ (id n) 1)))
                 (guard (== (id n) 99)
                  (assign (id n) 0)))))))))))
    (interp-design design '() n)))

;; Convenience: test GCD(a, b)
(define (test-gcd a b)
  (let ((design
         '(flat-design
           (process "GCD" "T"
            (ports
             (port "A" - (integer #f #f 32 (0 4294967295)))
             (port "B" - (integer #f #f 32 (0 4294967295)))
             (port "R" + (integer #f #f 32 (0 4294967295))))
            (chp
             (seq
              (var-decl "a" (integer #f #f 32 (0 4294967295)))
              (var-decl "b" (integer #f #f 32 (0 4294967295)))
              (loop
               (seq
                (recv (id A) (id a))
                (recv (id B) (id b))
                (loop
                 (sel
                  (guard (!= (id a) (id b))
                   (sel
                    (guard (> (id a) (id b))
                     (assign (id a)
                      (- (id a) (id b))))
                    (guard (> (id b) (id a))
                     (assign (id b)
                      (- (id b) (id a))))))))
                (send (id R) (id a))))))))))
    (interp-design design
                   (list (cons "A" (list a))
                         (cons "B" (list b)))
                   1000)))

;; Test scoping: variables declared in selection branches die at branch end.
;; The process: receive a value, classify it, send result.
;; Inside each branch, a local "tmp" is declared; it must not leak.
(define (test-scoping val)
  (let ((design
         '(flat-design
           (process "ScopeTest" "T"
            (ports
             (port "In" - (integer #f #f 8 (0 255)))
             (port "Out" + (integer #f #f 8 (0 255))))
            (chp
             (seq
              (var-decl "x" (integer #f #f 8 (0 255)))
              (var-decl "result" (integer #f #f 8 (0 255)))
              (recv (id In) (id x))
              (sel
               (guard (> (id x) 50)
                (seq
                 (var-decl-init "tmp" (integer #f #f 8 (0 255)) 100)
                 (assign (id result) (id tmp))))
               (guard (<= (id x) 50)
                (seq
                 (var-decl-init "tmp" (integer #f #f 8 (0 255)) 0)
                 (assign (id result) (id tmp)))))
              ;; After sel, "tmp" should not be visible.
              ;; "result" should be 100 (if val>50) or 0 (if val<=50)
              (send (id Out) (id result))))))))
    (interp-design design (list (cons "In" (list val))) 10)))

;; Test abort
(define (test-abort)
  (let ((design
         '(flat-design
           (process "AbortTest" "T"
            (ports
             (port "In" - (integer #f #f 8 (0 255))))
            (chp
             (seq
              (var-decl "x" (integer #f #f 8 (0 255)))
              (recv (id In) (id x))
              (abort)))))))
    (interp-design design (list (cons "In" (list 42))) 10)))

;; Test elab-loop: <i:4: Out!i>
(define (test-elab-loop)
  (let ((design
         '(flat-design
           (process "ElabLoopTest" "T"
            (ports
             (port "Out" + (integer #f #f 8 (0 255))))
            (chp
             (elab-loop "i" 4
              (send (id Out) (id i))))))))
    (interp-design design '() 10)))

;; Test swap procedure: +- (VAR) params pass by reference.
;; procedure swap(a : +-nat[8]; b : +-nat[8]) =
;;   begin var t : nat[8]; t := a; a := b; b := t end;
;; After swap(x, y): x has old y, y has old x.
(define (test-swap)
  ;; Register the swap procedure in the proc table
  (set! *proc-table* '())
  (proc-table-add! "swap"
    ;; params: list of (formal "name" mode type)
    (list (list 'formal "a" '+- '(integer #f #f 8 (0 255)))
          (list 'formal "b" '+- '(integer #f #f 8 (0 255))))
    ;; body: (seq (var-decl "t" ...) (assign t a) (assign a b) (assign b t))
    '(seq
      (var-decl "t" (integer #f #f 8 (0 255)))
      (assign (id t) (id a))
      (assign (id a) (id b))
      (assign (id b) (id t))))
  (let ((design
         '(flat-design
           (process "SwapTest" "T"
            (ports
             (port "RA" + (integer #f #f 8 (0 255)))
             (port "RB" + (integer #f #f 8 (0 255))))
            (chp
             (seq
              (var-decl-init "x" (integer #f #f 8 (0 255)) 10)
              (var-decl-init "y" (integer #f #f 8 (0 255)) 20)
              ;; apply swap(x, y) — x and y should be swapped
              (apply (id swap) (id x) (id y))
              ;; After swap: x should be 20, y should be 10
              (send (id RA) (id x))
              (send (id RB) (id y))))))))
    (interp-design design '() 10)))

;; ====================================================================
;; Short-circuit && and || test
;; ====================================================================

(define (test-short-circuit)
  (set! *proc-table* '())
  (proc-table-add! "side_effect"
    '()
    '(seq
      (print "  side_effect called!")
      (assign (id side_effect) 1)))
  ;; Build the test expressions using string->symbol so that the
  ;; && and || symbols are reliably constructed (some Schemes
  ;; reject || as a literal symbol since | is reader syntax).
  (let ((sym-and (string->symbol "&&"))
        (sym-or  (string->symbol "||")))
    (display "\n--- false && side_effect() — must NOT print ---") (newline)
    (let ((result (eval-expr (list sym-and #f '(apply (id side_effect)))
                             (env-empty) '())))
      (display "  result = ") (display result) (newline))
    (display "\n--- true || side_effect() — must NOT print ---") (newline)
    (let ((result (eval-expr (list sym-or #t '(apply (id side_effect)))
                             (env-empty) '())))
      (display "  result = ") (display result) (newline))
    (display "\n--- true && side_effect() — MUST print ---") (newline)
    (let ((result (eval-expr (list sym-and #t '(apply (id side_effect)))
                             (env-empty) '())))
      (display "  result = ") (display result) (newline))
    (display "\n--- false || side_effect() — MUST print ---") (newline)
    (let ((result (eval-expr (list sym-or #f '(apply (id side_effect)))
                             (env-empty) '())))
      (display "  result = ") (display result) (newline))))

(define (test-inc-dec)
  (let ((env (env-set (env-empty) "x" 10)))
    (display "\n--- x = 10 ---") (newline)
    (display "  post-inc(x) returns: ")
    (display (eval-expr '(post-inc (id x)) env '()))
    (display ", x is now: ")
    (display (env-lookup env "x")) (newline)
    (display "  post-dec(x) returns: ")
    (display (eval-expr '(post-dec (id x)) env '()))
    (display ", x is now: ")
    (display (env-lookup env "x")) (newline)))

(define (test-all-ops)
  (let ((env (env-set (env-set (env-empty) "a" 12) "b" 5)))
    (display "\n--- arithmetic (a=12, b=5) ---") (newline)
    (display "  a + b   = ") (display (eval-expr '(+ (id a) (id b)) env '())) (newline)
    (display "  a - b   = ") (display (eval-expr '(- (id a) (id b)) env '())) (newline)
    (display "  a * b   = ") (display (eval-expr '(* (id a) (id b)) env '())) (newline)
    (display "  a div b = ") (display (eval-expr '(/ (id a) (id b)) env '())) (newline)
    (display "  a mod b = ") (display (eval-expr '(% (id a) (id b)) env '())) (newline)
    (display "  a ** 2  = ") (display (eval-expr '(** (id a) 2) env '())) (newline)
    (display "\n--- relational ---") (newline)
    (display "  a < b   = ") (display (eval-expr '(< (id a) (id b)) env '())) (newline)
    (display "  a <= b  = ") (display (eval-expr '(<= (id a) (id b)) env '())) (newline)
    (display "  a > b   = ") (display (eval-expr '(> (id a) (id b)) env '())) (newline)
    (display "  a >= b  = ") (display (eval-expr '(>= (id a) (id b)) env '())) (newline)
    (display "  a = b   = ") (display (eval-expr '(== (id a) (id b)) env '())) (newline)
    (display "  a # b   = ") (display (eval-expr '(!= (id a) (id b)) env '())) (newline)
    (display "\n--- bitwise ---") (newline)
    (display "  a band b = ") (display (eval-expr '(& (id a) (id b)) env '())) (newline)
    (display "  a bor b  = ") (display (eval-expr '(| (id a) (id b)) env '())) (newline)
    (display "  a xor b  = ") (display (eval-expr '(^ (id a) (id b)) env '())) (newline)
    (display "  ~a (logical not, 12 → 0) = ")
    (display (eval-expr '(not (id a)) env '())) (newline)
    (display "\n--- shifts ---") (newline)
    (display "  a << 2  = ") (display (eval-expr '(<< (id a) 2) env '())) (newline)
    (display "  a >> 1  = ") (display (eval-expr '(>> (id a) 1) env '())) (newline)
    (display "\n--- unary ---") (newline)
    (display "  -a      = ") (display (eval-expr '(- (id a)) env '())) (newline)))

;; ====================================================================
;; Multi-process pipeline test
;; ====================================================================
;;
;; Two processes communicating via channel "c":
;;   Source: emits 10, 20, 30, 40, 50 on c
;;   Sink:   reads 5 values from c into a local var
;;
;; The scheduler should:
;;   1. Step Source until it blocks on c!10
;;   2. Step Sink until it blocks on c?
;;   3. Match the rendezvous (transfer 10)
;;   4. Source steps to c!20, Sink to c?
;;   5. ... and so on until both terminate.

(define (test-multi-pipeline)
  (let ((source (make-sproc "src"
    '(seq
      (send (id c) 10)
      (send (id c) 20)
      (send (id c) 30)
      (send (id c) 40)
      (send (id c) 50))))
        (sink (make-sproc "dst"
    '(seq
      (var-decl "x" (integer #f #f 8 (0 255)))
      (recv (id c) (id x))
      (recv (id c) (id x))
      (recv (id c) (id x))
      (recv (id c) (id x))
      (recv (id c) (id x))))))
    (run-multi-process (list source sink) 100)))

;; Three-stage buffer pipeline:
;;   src → b1 → b2 → dst
;; Channels: a, b, c (between stages)
;; src sends 1, 2, 3 on a
;; b1 forwards a → b
;; b2 forwards b → c
;; dst receives 3 values on c

(define (test-multi-buffer-chain)
  (let ((src (make-sproc "src"
    '(seq
      (send (id a) 1)
      (send (id a) 2)
      (send (id a) 3))))
        (b1 (make-sproc "b1"
    '(seq
      (var-decl "x" (integer #f #f 8 (0 255)))
      (recv (id a) (id x))
      (send (id b) (id x))
      (recv (id a) (id x))
      (send (id b) (id x))
      (recv (id a) (id x))
      (send (id b) (id x)))))
        (b2 (make-sproc "b2"
    '(seq
      (var-decl "y" (integer #f #f 8 (0 255)))
      (recv (id b) (id y))
      (send (id c) (id y))
      (recv (id b) (id y))
      (send (id c) (id y))
      (recv (id b) (id y))
      (send (id c) (id y)))))
        (dst (make-sproc "dst"
    '(seq
      (var-decl "z" (integer #f #f 8 (0 255)))
      (recv (id c) (id z))
      (recv (id c) (id z))
      (recv (id c) (id z))))))
    (run-multi-process (list src b1 b2 dst) 100)))

;; ====================================================================
;; Test: Enum types
;; ====================================================================
(define (test-enums)
  (display "\n--- Enum type tests ---") (newline)
  (let ((state-type '(enum-type "idle" "running" "done")))
    ;; enum-lit: named value → ordinal
    (display "  enum-lit idle    = ")
    (display (eval-expr `(enum-lit "idle" ,state-type) (env-empty) '()))
    (newline)
    (display "  enum-lit running = ")
    (display (eval-expr `(enum-lit "running" ,state-type) (env-empty) '()))
    (newline)
    (display "  enum-lit done    = ")
    (display (eval-expr `(enum-lit "done" ,state-type) (env-empty) '()))
    (newline)
    ;; first / last
    (display "  first(state) = ")
    (display (eval-expr `(first ,state-type) (env-empty) '()))
    (newline)
    (display "  last(state)  = ")
    (display (eval-expr `(last ,state-type) (env-empty) '()))
    (newline)
    ;; succ / pred
    (let ((e (env-set (env-empty) "s" 1)))
      (display "  succ(1) = ")
      (display (eval-expr '(succ (id s)) e '()))
      (newline)
      (display "  pred(1) = ")
      (display (eval-expr '(pred (id s)) e '()))
      (newline))
    ;; ord / val
    (display "  ord(running) = ")
    (display (eval-expr `(ord (enum-lit "running" ,state-type)) (env-empty) '()))
    (newline)
    (display "  val(2, state) = ")
    (display (eval-expr `(val 2 ,state-type) (env-empty) '()))
    (newline)
    ;; first/last on other types
    (display "  first(nat[3..10]) = ")
    (display (eval-expr '(first (integer #f #f 4 (3 10))) (env-empty) '()))
    (newline)
    (display "  last(nat[3..10])  = ")
    (display (eval-expr '(last (integer #f #f 4 (3 10))) (env-empty) '()))
    (newline)
    (display "  first(bits[8])    = ")
    (display (eval-expr '(first (integer #f #f 8 ())) (env-empty) '()))
    (newline)
    (display "  last(bits[8])     = ")
    (display (eval-expr '(last (integer #f #f 8 ())) (env-empty) '()))
    (newline)))

;; ====================================================================
;; Test: bitsize / bytesize
;; ====================================================================
(define (test-bitsize)
  (display "\n--- bitsize / bytesize tests ---") (newline)
  (display "  bitsize(nat[0..255])  = ")
  (display (eval-expr '(bitsize (integer #f #f 8 (0 255))) (env-empty) '()))
  (newline)
  (display "  bitsize(bits[32])     = ")
  (display (eval-expr '(bitsize (integer #f #f 32 ())) (env-empty) '()))
  (newline)
  (display "  bitsize(bool)         = ")
  (display (eval-expr '(bitsize (boolean #f)) (env-empty) '()))
  (newline)
  (display "  bitsize(enum 4 vals)  = ")
  (display (eval-expr '(bitsize (enum-type "a" "b" "c" "d")) (env-empty) '()))
  (newline)
  (display "  bytesize(bits[32])    = ")
  (display (eval-expr '(bytesize (integer #f #f 32 ())) (env-empty) '()))
  (newline)
  (display "  bytesize(bits[8])     = ")
  (display (eval-expr '(bytesize (integer #f #f 8 ())) (env-empty) '()))
  (newline)
  (display "  bytesize(nat[0..255]) = ")
  (display (eval-expr '(bytesize (integer #f #f 8 (0 255))) (env-empty) '()))
  (newline))

;; ====================================================================
;; Test: Bit range x{hi:lo}
;; ====================================================================
(define (test-bit-range)
  (display "\n--- bits (bit-range) tests ---") (newline)
  (let ((e (env-set (env-empty) "x" 305419896)))  ;; 0x12345678
    (display "  x = 0x12345678") (newline)
    (display "  x{7:0}   = ")
    (display (eval-expr '(bits (id x) 7 0) e '()))
    (newline)  ;; expect 0x78 = 120
    (display "  x{15:8}  = ")
    (display (eval-expr '(bits (id x) 15 8) e '()))
    (newline)  ;; expect 0x56 = 86
    (display "  x{23:16} = ")
    (display (eval-expr '(bits (id x) 23 16) e '()))
    (newline)  ;; expect 0x34 = 52
    (display "  x{31:24} = ")
    (display (eval-expr '(bits (id x) 31 24) e '()))
    (newline)  ;; expect 0x12 = 18
    (display "  x{3:0}   = ")
    (display (eval-expr '(bits (id x) 3 0) e '()))
    (newline)))  ;; expect 8

;; ====================================================================
;; Test: Reduce expressions
;; ====================================================================
(define (test-reduce)
  (display "\n--- reduce expression tests ---") (newline)
  ;; <+ i:5: i> = 0+1+2+3+4 = 10
  (display "  <+ i:5: i>     = ")
  (display (eval-expr '(reduce-add "i" 5 (id i)) (env-empty) '()))
  (newline)
  ;; <* i:5: i+1> = 1*2*3*4*5 = 120
  (display "  <* i:5: i+1>   = ")
  (display (eval-expr '(reduce-mul "i" 5 (+ (id i) 1)) (env-empty) '()))
  (newline)
  ;; <| i:4: 1<<i> = 1|2|4|8 = 15
  (display "  <| i:4: 1<<i>  = ")
  (display (eval-expr '(reduce-or "i" 4 (<< 1 (id i))) (env-empty) '()))
  (newline)
  ;; <^ i:3: i> = 0^1^2 = 3
  (display "  <^ i:3: i>     = ")
  (display (eval-expr '(reduce-xor "i" 3 (id i)) (env-empty) '()))
  (newline)
  ;; <+ i:0: i> = identity = 0 (empty sum)
  (display "  <+ i:0: i>     = ")
  (display (eval-expr '(reduce-add "i" 0 (id i)) (env-empty) '()))
  (newline))


;; ====================================================================
;; Test: set types
;; ====================================================================
(define (test-sets)
  (display "\n--- set type tests ---") (newline)
  (let ((e (env-empty)))
    (display "  {idle,done} = ")
    (display (eval-expr '(set-lit (enum-type "idle" "running" "done")
                                  0 2) e '()))
    (newline)
    (display "  {} = ")
    (display (eval-expr '(set-empty) e '()))
    (newline)
    (display "  {idle} + {done} = ")
    (display (eval-expr '(set-union
                           (set-lit (enum-type "idle" "running" "done") 0)
                           (set-lit (enum-type "idle" "running" "done") 2))
                        e '()))
    (newline)
    (display "  {idle,running} * {running,done} = ")
    (display (eval-expr '(set-intersect
                           (set-lit (enum-type "idle" "running" "done") 0 1)
                           (set-lit (enum-type "idle" "running" "done") 1 2))
                        e '()))
    (newline)
    (display "  running in {idle,running} = ")
    (display (eval-expr '(set-member 1
                           (set-lit (enum-type "idle" "running" "done") 0 1))
                        e '()))
    (newline)
    (display "  done in {idle,running} = ")
    (display (eval-expr '(set-member 2
                           (set-lit (enum-type "idle" "running" "done") 0 1))
                        e '()))
    (newline)))

;; Test: record channels
(define (test-record-channels)
  (display "\n--- record channel tests ---") (newline)
  (let ((src (make-sproc "src" '(send (id c) (id rec))))
        (dst (make-sproc "dst" '(seq (var-decl "r" (integer #f #f 10 (0 999)))
                                     (recv (id c) (id r))))))
    (sproc-set-env! src (env-set (env-empty) "rec"
                                 (list (cons "x" 10) (cons "y" 20))))
    (run-multi-process (list src dst) 100)
    (display "  dst.r = ") (display (env-lookup (sproc-env dst) "r")) (newline)))

;; Test: real parallel composition
(define (test-real-par)
  (display "\n--- real parallel tests ---") (newline)
  (let ((design
         '(flat-design
           (process "ParTest" "T"
            (ports (port "RX" + (integer #f #f 8 (0 255))) (port "RY" + (integer #f #f 8 (0 255))))
            (chp
             (seq
              (var-decl-init "x" (integer #f #f 8 (0 255)) 0)
              (var-decl-init "y" (integer #f #f 8 (0 255)) 0)
              (par
               (assign (id x) 42)
               (assign (id y) 99))
              (send (id RX) (id x))
              (send (id RY) (id y))))))))
    (interp-design design '() 10)))

;; Test: open arrays
(define (test-open-arrays)
  (display "\n--- open array tests ---") (newline)
  (let ((e (env-set (env-empty) "arr" (list 10 20 30 40 50))))
    (display "  first(arr) = ")
    (display (eval-expr '(array-first (id arr)) e '()))
    (newline)
    (display "  last(arr) = ")
    (display (eval-expr '(array-last (id arr)) e '()))
    (newline))
  (let ((e (env-set (env-empty) "oa" (list 'open-array 3 7
              (list 100 200 300 400 500)))))
    (display "  first(oa) = ")
    (display (eval-expr '(array-first (id oa)) e '()))
    (newline)
    (display "  last(oa) = ")
    (display (eval-expr '(array-last (id oa)) e '()))
    (newline)))

;; ====================================================================
;; Test: eval-expr with alist (elaboration) environments
;; ====================================================================
;;
;; Verifies that the environment interface dispatchers correctly handle
;; alist-based environments (the same representation as env.scm).

(define (test-elab-env)
  ;; Create an alist env matching env.scm's #(env parent bindings imports)
  (let ((env (vector 'env #f '(("x" . 42) ("y" . 7)) '())))
    (display "\n--- eval-expr with alist env ---") (newline)
    (display "  x + y = ")
    (display (eval-expr '(+ (id x) (id y)) env '()))
    (newline)
    (display "  x * y = ")
    (display (eval-expr '(* (id x) (id y)) env '()))
    (newline)
    (display "  x - y = ")
    (display (eval-expr '(- (id x) (id y)) env '()))
    (newline)
    (display "  x > y = ")
    (display (eval-expr '(> (id x) (id y)) env '()))
    (newline)
    ;; Test env-set: bind a new variable via env-set, then look it up
    (let ((env2 (env-set env "z" 100)))
      (display "  z (after env-set) = ")
      (display (eval-expr '(id z) env2 '()))
      (newline)
      (display "  x + z = ")
      (display (eval-expr '(+ (id x) (id z)) env2 '()))
      (newline))
    ;; Test env-update!: mutate an existing binding
    (env-update! env "x" 99)
    (display "  x (after update! to 99) = ")
    (display (eval-expr '(id x) env '()))
    (newline)
    ;; Test child scope (push/pop)
    (let* ((child (env-push-scope env))
           (child2 (env-set child "w" 5)))
      (display "  w (child scope) = ")
      (display (eval-expr '(id w) child2 '()))
      (newline)
      (display "  x (visible from child) = ")
      (display (eval-expr '(id x) child2 '()))
      (newline))))

(display "CHP-3 interpreter loaded.") (newline)
(display "  (test-buffer '(42 100 0))  — run buffer with inputs") (newline)
(display "  (test-counter 5)           — run counter for 5 outputs") (newline)
(display "  (test-gcd 48 18)           — compute GCD(48,18)") (newline)
(display "  (test-scoping 75)          — test selection scoping") (newline)
(display "  (test-abort)               — test abort statement") (newline)
(display "  (test-elab-loop)           — test <i:4:Out!i>") (newline)
(display "  (test-swap)                — test +- (VAR) pass-by-ref") (newline)
(display "  (test-short-circuit)       — test && and || short-circuit") (newline)
(display "  (test-inc-dec)             — test post-inc and post-dec") (newline)
(display "  (test-all-ops)             — test all binary/unary operators") (newline)
(display "  (test-multi-pipeline)      — multi-process Source→Sink") (newline)
(display "  (test-multi-buffer-chain)  — 4-process chain src→b1→b2→dst") (newline)
(display "  (test-enums)               — enum types, first/last/succ/pred/ord/val") (newline)
(display "  (test-bitsize)             — bitsize/bytesize on types") (newline)
(display "  (test-bit-range)           — x{hi:lo} bit extraction") (newline)
(display "  (test-reduce)              — <+ <* <| <^ reduce expressions") (newline)
(display "  (test-sets)                — set types: union, intersect, member") (newline)
(display "  (test-record-channels)     — records through channels") (newline)
(display "  (test-real-par)            — real parallel composition") (newline)
(display "  (test-open-arrays)         — open array first/last at runtime") (newline)
(display "  (test-elab-env)            — eval-expr with alist (elab) env") (newline)
