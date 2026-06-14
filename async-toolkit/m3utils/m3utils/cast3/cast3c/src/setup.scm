;; setup.scm — cast3c initialization
;;
;; Loads the shared cspc compiler infrastructure and then the
;; cast3c-specific modules.  This is the file loaded by Main.m3's
;; LoadSetup procedure.
;;
;; Language mode: after loading cspc.scm (which defines
;; *language-mode* with default 'fcsp), we set it to 'chp3 so that
;; any dialect-gated behavior in shared code takes the CHP-3 branch.
;; See the "Language mode" block near the top of csp/src/cspc.scm
;; and cast3/AGENTS.md "MODE ISOLATION PRINCIPLE" for the contract.

(require-modules "basic-defs" "m3" "hashtable" "set" "display")

(define *m3utils* (Env.Get "M3UTILS"))

;; Detect build target platform: ARM64_DARWIN, AMD64_LINUX, etc.
;; Uses TARGET env var if set, else detects from uname.
(define *target*
  (let ((env-target (Env.Get "TARGET")))
    (if (and (string? env-target) (> (string-length env-target) 0))
        env-target
        (let* ((tmp-file (string-append *m3utils* "/.target-detect"))
               (_  (system (string-append
                            "echo $(uname -m)_$(uname -s) > " tmp-file)))
               (raw (call-with-input-file tmp-file
                      (lambda (p)
                        (let loop ((acc '()))
                          (let ((c (read-char p)))
                            (if (or (eof-object? c) (char=? c #\newline))
                                (list->string (reverse acc))
                                (loop (cons c acc))))))))
               (_ (system (string-append "rm -f " tmp-file))))
          (cond ((string=? raw "arm64_Darwin")  "ARM64_DARWIN")
                ((string=? raw "x86_64_Linux")  "AMD64_LINUX")
                ((string=? raw "x86_64_Darwin") "AMD64_DARWIN")
                (else "ARM64_DARWIN"))))))

;; Add cspc and cast3c source directories to load path
(set! **scheme-load-path**
  (cons (string-append *m3utils* "/cast3/cast3c/src")
        (cons (string-append *m3utils* "/csp/src")
              **scheme-load-path**)))

;; Load the shared cspc compiler infrastructure.
;; cspc.scm loads all 40+ pass files (analyze, blocking, codegen-m3,
;; driver, etc.).  driver.scm defines drive! which we don't use but
;; is harmless to load.
(dis "=====  LOADING CSPC INFRASTRUCTURE ..." dnl dnl)
(load "cspc.scm")
(dis "=====  CSPC INFRASTRUCTURE LOADED." dnl dnl)

;; Switch shared infrastructure into CHP-3 mode.  cspc leaves the
;; default ('fcsp) alone; cast3c overrides here so that any mode-gated
;; behavior downstream takes the CHP-3 branch.
(set! *language-mode* 'chp3)

;; Override smush-type for CHP-3: preserve declared type when it has
;; a non-empty interval (checked type like nat[0..255] or int[-128..127]).
;; In FCSP, propose-types! widening is correct. In CHP-3, checked types
;; must keep their declared intervals so codegen skips masking and the
;; pre-assignment range check enforces the bounds.
(let ((original-smush-type smush-type))
  (set! smush-type
    (lambda (decl prop)
      (if (and (chp3-mode?)
               (pair? decl)
               (integer-type? decl)
               (>= (length decl) 5)
               (pair? (car (cddddr decl))))  ;; non-empty interval
          ;; CHP-3 checked type: use declared type (preserves interval)
          ;; but take the wider width from proposed if larger.
          (let ((dw (cadddr decl))
                (pw (if (and (pair? prop) (integer-type? prop))
                        (cadddr prop) 0)))
            (if (and (number? dw) (number? pw) (> pw dw))
                ;; Proposed type is wider — use proposed width with declared interval
                (make-integer (cadr decl) (caddr decl) pw (car (cddddr decl)))
                ;; Declared width is fine — keep declared type as-is
                decl))
          ;; Non-CHP-3 or unchecked type: original behavior
          (original-smush-type decl prop)))))

;; Comparison range functions for CHP-3.
;; These are defined in bigint.scm but may not survive mscheme's
;; load-path scoping.  Redefine here to ensure availability.
(define (range-<  a b) *range-bit*)
(define (range->  a b) *range-bit*)
(define (range-<= a b) *range-bit*)
(define (range->= a b) *range-bit*)
(define (range-== a b) *range-bit*)
(define (range-!= a b) *range-bit*)

;; CHP-3 floored div/mod: override bigdiv/bigmod to not crash the
;; constant folder on division by zero.  The compiled bigdiv/bigmod
;; from bigint.scm throw (error "div: division by zero") which aborts
;; the entire compilation.  Return 0 (like big/ for truncated FCSP)
;; so constant folding doesn't crash.  The runtime zero-check is
;; emitted by the lowerer for div/mod expressions.
(let ((orig-bigdiv bigdiv)
      (orig-bigmod bigmod))
  (set! bigdiv (lambda (a b) (if (zero? b) 0 (orig-bigdiv a b))))
  (set! bigmod (lambda (a b) (if (zero? b) 0 (orig-bigmod a b)))))

;; CHP-3 truncated mod range function.
;; The compiled expr-range dispatches via (eval (symbol-append 'range- op))
;; for the % operator.  range-% is defined in bigint.scm but may not
;; survive mscheme's compiled/interpreted boundary (same as range-< etc.).
(define (range-% a b)
  (if (or (range-is-zero? b) (range-infinite? a) (range-infinite? b))
      *range-complete*
      (let ((bmax (xnum-max (xnum-abs (range-min b))
                             (xnum-abs (range-max b)))))
        (make-range (xnum-- 0 (xnum-- bmax 1))
                    (xnum-- bmax 1)))))

;; keep->string: alias for symbol->string marking legitimate display uses.
;; Must be defined before cast3c-symtab.scm and other modules that use it.
(define keep->string symbol->string)

;; Type predicates: use the originals from type.scm.
;; After #118 (sexp-name fix), all type tags are interned symbols,
;; so eq? works correctly across compiled/interpreted boundaries.
;; No overrides needed.

;; Override fold-constants boolean-binops for CHP-3 mode.
;; FCSP uses Scheme's `and`/`or` for & | operators (boolean coercion).
;; CHP-3 uses & | ^ as BITWISE integer operators.
;; Polymorphic: bitwise on integers, logical on booleans.
(define (chp3-bitwise-and a b)
  (if (and (boolean? a) (boolean? b)) (and a b) (bitwise-and a b)))
(define (chp3-bitwise-or a b)
  (if (and (boolean? a) (boolean? b)) (or a b) (bitwise-ior a b)))
(define (chp3-bitwise-xor a b)
  (if (and (boolean? a) (boolean? b))
      (not (eq? a b))
      (bitwise-xor a b)))
(set! *boolean-binops*
  (list
   `(== integer ,=)
   `(== boolean ,eq?)
   `(!= integer ,(lambda(a b)(not (= a b))))
   `(<  integer ,<)
   `(>  integer ,>)
   `(>= integer ,>=)
   `(<= integer ,<=)
   `(^  *       ,chp3-bitwise-xor)
   `(&  *       ,chp3-bitwise-and)
   `(|  *       ,chp3-bitwise-or)
   `(&& *       ,chp3-bitwise-and)
   `(|| *       ,chp3-bitwise-or)))

;; Diagnostic: wrap 'error' to show more context on bare (error) calls.
;; The scompiled codegen-m3.scm has many (error) with no message.
(define *original-error* error)
;; Diagnostic: enhanced error for bare (error) calls from scompiled
;; codegen-m3.scm.  The binary has many (error) with no message;
;; this wrapper shows the current statement and type context.
(define (error . args)
  (if (null? args)
      (begin
        (display "DIAGNOSTIC: bare (error) called in scompiled code")
        (newline)
        (display "  *visit-s* = ") (display *visit-s*) (newline)
        (display "  *m3t* = ") (display *m3t*) (newline)
        (display "  *stage* = ") (display *stage*) (newline)
        (*original-error*))
      (apply *original-error* args)))

;; cspc's setup.scm defines these globals; we need them too.
(define debug #f)

(define *cell*        '())
(define *data*        '())
(define *cellinfo*    '())

(define funcs       '())
(define structs     '())
(define refparents  '())
(define declparents '())
(define inits       '())
(define text        '())

(define *the-proc-type-name* #f)
(define *the-text*           #f)
(define *the-structs*        #f)
(define *the-funcs*          #f)
(define *the-inits*          #f)
(define *the-initvars*       #f)
(define *the-func-tbl*       #f)
(define *the-struct-tbl*     #f)

(set-rt-error-mapping! #f)
(set-warnings-are-errors! #t)

(define lisp0 #f)
(define lisp1 #f)

(define *the-prog-name* #f)
(define inits1 #f)
(define text0 #f)
(define text1 #f)
(define text2 #f)
(define text3 #f)
(define text4 #f)
(define text5 #f)
(define text5.1 #f)
(define text5.2 #f)
(define text6 #f)
(define text7 #f)
(define text8 #f)
(define text9 #f)
(define text10 #f)

(define *the-ass-tbl* #f)
(define *the-use-tbl* #f)
(define *the-dcl-tbl* #f)
(define *the-arr-tbl* #f)
(define *the-prt-tbl* #f)
(define *the-rng-tbl* #f)
(define *the-loop-indices* #f)
(define *proposed-types* #f)

(define *the-globals* #f)
(define *the-global-ranges* #f)
(define *the-struct-decls* #f)

(define *proc-context* #f)
(define *stage* #f)

(define *ai* #f)

;; Build directory for M3 output.  Override the compiled codegen-m3.scm's
;; (build-dir) so it reads from our interpreted *build-dir*.
(define *build-dir* "build/src/")
(define (build-dir) *build-dir*)

;; Node-type modules (accessor abstractions for S-expression nodes).
;; No deps on cspc or elaborator — load before both.
(load (string-append *m3utils* "/cast3/elaborate/src/node-id.scm"))
(load (string-append *m3utils* "/cast3/elaborate/src/node-integer.scm"))
(load (string-append *m3utils* "/cast3/elaborate/src/node-member-access.scm"))

;; process-type accessors — loaded inline because node-process-type.scm
;; conflicts with types.scm (port-name/port-dir/port-type clash).
(define (process-type? x) (and (pair? x) (eq? (car x) 'process-type)))
(define (process-type-children node)
  (if (not (process-type? node))
      (error "process-type-children: not a process-type" node)
      (cdr node)))

;; Elaborator modules are loaded on demand by cast3c-compile-one!
;; (not at startup — they conflict with some cspc definitions).
(define *elaborator-loaded* #f)
(define (ensure-elaborator-loaded!)
  (if (not *elaborator-loaded*)
      (begin
        ;; Node accessor modules FIRST — types.scm depends on predicates
        ;; like enum-type?, record-type?, channel-type? etc.
        (load (string-append *m3utils* "/cast3/elaborate/src/cast3-accessors.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-id.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-named-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-sel.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-represents-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-encoding-explicit.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-enum-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-record-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-recv.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-send.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-assign.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-member-access.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-qualified-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-set-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-channel-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-type-def.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-instantiated-type.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-formal.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-const-def.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-var-decl.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-assert.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-print.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-array-access.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-apply.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-call-qualified.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-func-def.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-chan-decl.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-instance.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-generic-interface.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-chp-proc-def.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-block.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-port-def.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-array-type.scm"))
        ;; node-sbits-type.scm and node-bits-type.scm deleted (legacy tags removed)
        (load (string-append *m3utils* "/cast3/elaborate/src/node-interface.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-module.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-generic-module.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-reveal.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-loop.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-do.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-skip.scm"))
        ;; node-nat-type.scm and node-int-type.scm deleted (legacy tags removed)
        (load (string-append *m3utils* "/cast3/elaborate/src/node-unpack.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-qualified.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-ghost-var-decl.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-elab-loop.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/node-range.scm"))
        ;; types.scm AFTER node modules — it uses their predicates
        (load (string-append *m3utils* "/cast3/elaborate/src/types.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/env.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/generics.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-util.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/interp.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-const.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-resolve.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-typecheck.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elaborate.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/cast3-to-csp.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/cast3c-types.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/serialize-env.scm"))
        (set! *elaborator-loaded* #t))))

;; Symbol table accessors (no deps on elaborator).
(load "cast3c-symtab.scm")

;; Node accessor modules (from elaborate/src).  Loaded before cast3c
;; modules that depend on them.
(load (string-append *m3utils* "/cast3/elaborate/src/node-id.scm"))
(load (string-append *m3utils* "/cast3/elaborate/src/node-assign.scm"))
(load (string-append *m3utils* "/cast3/elaborate/src/node-const-def.scm"))
(load (string-append *m3utils* "/cast3/elaborate/src/node-interface.scm"))

;; Load cast3c-specific modules.  These are loaded in dependency order:
;; error first (no deps), then lower and rangecheck (no cross-deps),
;; then procedures (depends on lower+rangecheck), then tasks (depends
;; on adapter), then topology (depends on adapter+tasks).
(load "cast3c-error.scm")
(load "cast3c-lower.scm")
(load "cast3c-rangecheck.scm")
(load "cast3c-generics.scm")
(load "cast3c-topology.scm")

;; Node accessor modules (from elaborate/src).
(load (string-append *m3utils* "/cast3/elaborate/src/node-id.scm"))
(load (string-append *m3utils* "/cast3/elaborate/src/node-assign.scm"))
(load (string-append *m3utils* "/cast3/elaborate/src/node-const-def.scm"))

;; Override assignment-range to handle sequential-loop/parallel-loop.
;; The compiled loop? in interval.scm uses member with compiled symbols
;; that don't match symbols created by make-runtime-repl-selection
;; (compiled quasiquote in selection.scm).  This override uses eq?
;; on (car ass-stmt) to dispatch loop types correctly.
(let ((orig-assignment-range assignment-range))
  (set! assignment-range
    (lambda (ass port-tbl)
      (if (< (length ass) 4)
          *range-complete*
          (let ((ass-stmt (car ass)))
            (if (and (pair? ass-stmt)
                     (memq (car ass-stmt)
                           '(loop parallel-loop sequential-loop)))
                (let* ((syms     (cadr ass))
                       (the-range (caddr ass-stmt))
                       (min-expr  (cadr the-range))
                       (max-expr  (caddr the-range)))
                  (make-range (range-min (expr-range min-expr syms))
                              (range-max (expr-range max-expr syms))))
                (orig-assignment-range ass port-tbl)))))))

;; cast3c-driver.scm provides the compilation flow and entry points.
(load "cast3c-driver.scm")

;; Silence cspc debug output (dis) during compilation unless
;; CAST3C_DEBUG is set.  Save the real dis for profiler reports.
(define *real-dis* dis)
(if (not (equal? (Env.Get "CAST3C_DEBUG") "1"))
    (set! dis (lambda x #f)))

;; Sampling profiler — define no-ops for binaries that lack the
;; primitives, then call. New binaries override these with real impls.
(define (sampling-profiler-reset) #f)
(define (sampling-profiler-start . args) #f)
(define (sampling-profiler-stop) #f)
(define (sampling-profiler-report . args) #f)
(sampling-profiler-reset)
(sampling-profiler-start)

(display "cast3c setup complete.") (newline)
