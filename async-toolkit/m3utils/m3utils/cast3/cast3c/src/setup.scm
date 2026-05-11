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

;; Comparison range functions for CHP-3.
;; These are defined in bigint.scm but may not survive mscheme's
;; load-path scoping.  Redefine here to ensure availability.
(define (range-<  a b) *range-bit*)
(define (range->  a b) *range-bit*)
(define (range-<= a b) *range-bit*)
(define (range->= a b) *range-bit*)
(define (range-== a b) *range-bit*)
(define (range-!= a b) *range-bit*)

;; Type predicate overrides for CHP-3.
;; The scompiled codegen-m3.scm has type predicates that use eqv?
;; for symbol comparison. When types are constructed at runtime
;; (by the adapter), the symbols may not be eq? to the scompiled
;; symbols. Override with string=? comparison.
(define (array-type? t)
  (and (pair? t) (symbol? (car t))
       (string=? (symbol->string (car t)) "array")))
(define (struct-type? t)
  (and (pair? t) (symbol? (car t))
       (string=? (symbol->string (car t)) "structure")))
(define (boolean-type? t)
  (and (pair? t) (symbol? (car t))
       (string=? (symbol->string (car t)) "boolean")))
(define (integer-type? t)
  (and (pair? t) (symbol? (car t))
       (string=? (symbol->string (car t)) "integer")))
(define (string-type? t)
  (and (pair? t) (symbol? (car t))
       (string=? (symbol->string (car t)) "string")))

;; Override m3-write-shared-locals: the scompiled version uses old
;; type predicates (eqv? instead of string=?) in m3-convert-vardecl
;; → m3-type → array-type?. Scompiled functions have hardwired
;; internal references so we can't override just the predicate.
;; Full replacement with runtime type dispatch.
(define *orig-m3-convert-vardecl* m3-convert-vardecl)
(define *orig-m3-write-shared-locals* m3-write-shared-locals)
(define (m3-write-shared-locals w the-blocks cell-info the-decls)
  (let* ((shared-local-ids (m3-frame-variables the-blocks the-decls cell-info))
         (v1s (map (curry find-decl the-decls) shared-local-ids)))
    (w "    (* shared locals list *)" dnl)
    (for-each
     (lambda (v1)
       (if v1
           (let* ((id (get-var1-id v1))
                  (ty (get-decl1-type (get-var1-decl1 v1)))
                  (m3id (m3-ident id))
                  (decl-text
                   (if (array-type? ty)
                       ;; Array: ARRAY [lo..hi] OF elem-type
                       (let* ((extent (array-extent ty))
                              (elem (array-elemtype ty))
                              (lo (m3-native-literal (cadr extent)))
                              (hi (m3-native-literal (caddr extent)))
                              (elem-dt (m3-map-decltype elem))
                              (elem-str (if elem-dt (sa elem-dt ".T") "DynamicInt.T")))
                         (sa (pad 40 m3id)
                             " : ARRAY [ " lo " .. " hi " ] OF " elem-str
                             " (*" (stringify v1) "*);"))
                       ;; Non-array: use the scompiled m3-convert-vardecl
                       (*orig-m3-convert-vardecl* v1))))
             (w "    " decl-text dnl))))
     (filter identity v1s))
    (w dnl "    (* dynamic scratchpad *)" dnl)
    (w "    " (pad 40 "a, b, c") " : DynamicInt.T;" dnl)))

;; Override m3-frame-variables: the scompiled version's compose()
;; closures capture old type predicates that use eqv? instead of
;; string=?.  Re-implement with runtime type predicates.
(define *orig-m3-frame-variables* m3-frame-variables)
(define (m3-frame-variables the-blocks the-decls cell-info)
  (let* ((svars (get-shared-variables the-blocks cell-info))
         (dvars (map get-var1-id
                     (filter (compose m3-dynamic-int-type? get-var1-type)
                             the-decls)))
         (wvars (map get-var1-id
                     (filter (compose m3-wide-int-type? get-var1-type)
                             the-decls)))
         (avars (map get-var1-id
                     (filter (lambda (d) (array-type? (get-var1-type d)))
                             the-decls)))
         (tvars (map get-var1-id
                     (filter (lambda (d) (struct-type? (get-var1-type d)))
                             the-decls))))
    (set-union svars dvars wvars avars tvars)))

;; Override fold-constants boolean-binops for CHP-3 mode.
;; FCSP uses Scheme's `and`/`or` for & | operators (boolean coercion).
;; CHP-3 uses & | ^ as BITWISE integer operators.
(define (chp3-bitwise-and a b) (bitwise-and a b))
(define (chp3-bitwise-or a b) (bitwise-ior a b))
(define (chp3-bitwise-xor a b) (bitwise-xor a b))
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

;; Elaborator modules are loaded on demand by cast3c-compile-one!
;; (not at startup — they conflict with some cspc definitions).
(define *elaborator-loaded* #f)
(define (ensure-elaborator-loaded!)
  (if (not *elaborator-loaded*)
      (let (;; Save cspc type functions before the elaborator clobbers them.
            ;; elaborate/src/types.scm redefines array-type?, struct-type?,
            ;; make-array-type, boolean-type?, integer-type?, string-type?
            ;; with incompatible signatures (elaborator uses 'array-type
            ;; tags, cspc uses 'array tags).
            (saved-array-type?     array-type?)
            (saved-struct-type?    struct-type?)
            (saved-boolean-type?   boolean-type?)
            (saved-integer-type?   integer-type?)
            (saved-string-type?    string-type?)
            (saved-make-array-type make-array-type))
        (load (string-append *m3utils* "/cast3/elaborate/src/types.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/env.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/generics.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-util.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/cast3-accessors.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/interp.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-const.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-resolve.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-typecheck.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elaborate.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/cast3-to-csp.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/cast3c-types.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/serialize-env.scm"))
        ;; Restore cspc type functions that were clobbered.
        (set! array-type?     saved-array-type?)
        (set! struct-type?    saved-struct-type?)
        (set! boolean-type?   saved-boolean-type?)
        (set! integer-type?   saved-integer-type?)
        (set! string-type?    saved-string-type?)
        (set! make-array-type saved-make-array-type)
        (set! *elaborator-loaded* #t))))

;; Symbol table accessors (no deps on elaborator).
(load "cast3c-symtab.scm")

;; Load cast3c-specific modules.  These are loaded in dependency order:
;; adapter first (no deps), then records and rangecheck (no cross-deps),
;; then procedures (depends on records+rangecheck), then tasks (depends
;; on adapter), then topology (depends on adapter+tasks).
(load "cast3c-records.scm")
(load "cast3c-lower.scm")
(load "cast3c-rangecheck.scm")
(load "cast3c-generics.scm")
(load "cast3c-topology.scm")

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
