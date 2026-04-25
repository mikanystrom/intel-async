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

;; Register readHexInts as returning integer so type inference works.
;; It's a CSP intrinsic (CspIntrinsics.readHexInts) that returns the
;; count of values read.  Without this, the compiler can't infer the
;; type of variables assigned from readHexInts().
(set! *special-return-funcs*
  (cons '(readHexInts (integer 0 0 32 ())) *special-return-funcs*))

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
      (begin
        (load (string-append *m3utils* "/cast3/elaborate/src/types.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/env.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/generics.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-util.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-const.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-resolve.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elab-typecheck.scm"))
        (load (string-append *m3utils* "/cast3/elaborate/src/elaborate.scm"))
        (set! *elaborator-loaded* #t))))

;; Load cast3c-specific modules.  These are loaded in dependency order:
;; adapter first (no deps), then records and rangecheck (no cross-deps),
;; then procedures (depends on records+rangecheck), then tasks (depends
;; on adapter), then topology (depends on adapter+tasks).
(load "cast3c-adapter.scm")
(load "cast3c-records.scm")
(load "cast3c-rangecheck.scm")
(load "cast3c-procedures.scm")
(load "cast3c-tasks.scm")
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
