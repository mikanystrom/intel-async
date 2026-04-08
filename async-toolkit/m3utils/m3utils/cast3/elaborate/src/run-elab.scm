;; run-elab.scm — driver to parse + elaborate a .cast3 file
;;
;; Usage: set env var CAST3_INPUT to the .sexp file path, then:
;;   mscheme -e '(load "run-elab.scm")'
;;
;; Or provide the sexp file as a command-line argument.

;; Set this to the absolute path of the elaborate/src/ directory,
;; or use MSCHEMEPATH to include it.
(define *elab-dir*
  (let ((env-val #f))  ;; could read from env if available
    ;; Default: assume files are in the same directory as this file,
    ;; or at this absolute path.  Adjust as needed.
    "/Users/cast3dev/repo/async-toolkit/m3utils/m3utils/cast3/elaborate/src/"))

(load (string-append *elab-dir* "types.scm"))
(load (string-append *elab-dir* "env.scm"))
(load (string-append *elab-dir* "generics.scm"))
(load (string-append *elab-dir* "elaborate.scm"))

;; Read the input file path from *args* or a global
(define (run-elaborate input-file)
  (let* ((sexp (call-with-input-file input-file (lambda (p) (read p))))
         (result (elaborate sexp)))
    (pp-flat-design result)))
