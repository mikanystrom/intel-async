;; setup.scm — cast3c initialization
;;
;; Loads the shared cspc compiler infrastructure and then the
;; cast3c-specific modules.  This is the file loaded by Main.m3's
;; LoadSetup procedure.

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

;; The cast3c-specific .scm files (adapter, records, rangecheck,
;; procedures, tasks, topology) are compiled into the cast3c binary
;; via LinkCompiledSchemeAs and are already registered.
;;
;; cast3c.scm defines the compilation flow (cast3c-compile-sexp!,
;; cast3c-init-globals!, cast3c-build-cellinfo, etc.) and is also
;; compiled into the binary.
;;
;; cast3c-driver.scm provides top-level entry points (cast3c-compile-file!,
;; cast3c-compile-cast3!, cast3c-compile-design!) and is loaded at runtime.
(load "cast3c-driver.scm")

(display "cast3c setup complete.") (newline)
