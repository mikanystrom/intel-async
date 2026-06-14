;; run-elab.scm — driver to parse + elaborate a .cast3 file
;;
;; Usage: set env var CAST3_INPUT to the .sexp file path, then:
;;   mscheme -e '(load "run-elab.scm")'
;;
;; Or provide the sexp file as a command-line argument.

;; Set this to the absolute path of the elaborate/src/ directory,
;; or use MSCHEMEPATH to include it.
(define *elab-dir*
  (let ((m3utils (Env.Get "M3UTILS")))
    (if (and (string? m3utils) (> (string-length m3utils) 0))
        (string-append m3utils "/cast3/elaborate/src/")
        ;; Fallback: assume cwd is the m3utils root
        "cast3/elaborate/src/")))

(load (string-append *elab-dir* "types.scm"))
(load (string-append *elab-dir* "env.scm"))
(load (string-append *elab-dir* "generics.scm"))
(load (string-append *elab-dir* "elaborate.scm"))

;; Read the input file path from *args* or a global
(define (run-elaborate input-file)
  (let* ((sexp (call-with-input-file input-file (lambda (p) (read p))))
         (result (elaborate sexp)))
    (pp-flat-design result)))
