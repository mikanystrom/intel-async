;; cast3c-error.scm — Standard error reporting for cast3c
;;
;; Every error in the compiler pipeline should use compiler-error.
;; It formats a consistent message with pass name and context,
;; then calls (error ...) to abort.  NEVER returns.
;;
;; Usage:
;;   (compiler-error "lower" "unknown expression type"
;;     `((tag . ,tag) (module . ,*current-module*)))
;;
;;   (compiler-error "records" "unknown enum value"
;;     `((enum . ,enum-name) (value . ,value-name)))
;;
;; The context alist is optional.  Each key-value pair is printed
;; as key=value in brackets after the message.

;; Convert any value to a short display string.
;; Uses only primitives available in mscheme (no call-with-output-string).
(define (compiler-error-stringify v)
  (cond
   ((string? v) v)
   ((symbol? v) (symbol->string v))
   ((number? v) (number->string v))
   ((boolean? v) (if v "#t" "#f"))
   ((null? v) "()")
   ((pair? v)
    (string-append "("
      (compiler-error-stringify (car v))
      (if (pair? (cdr v))
          (string-append " " (compiler-error-stringify (cadr v)) " ...")
          (if (null? (cdr v)) "" (string-append " . " (compiler-error-stringify (cdr v)))))
      ")"))
   (else "?")))

;; Format context alist as " [key=val key=val ...]".
(define (compiler-error-format-context ctx)
  (if (or (null? ctx) (not (pair? ctx)))
      ""
      (string-append " ["
        (let loop ((items ctx) (acc ""))
          (if (null? items) acc
              (let* ((kv (car items))
                     (k (symbol->string (car kv)))
                     (v (compiler-error-stringify (cdr kv)))
                     (sep (if (string=? acc "") "" " ")))
                (loop (cdr items)
                      (string-append acc sep k "=" v)))))
        "]")))

;; Standard compiler error.  Never returns.
;;   pass    — string: "lower", "records", "topology", "driver", etc.
;;   msg     — string: what went wrong
;;   context — optional alist: ((key . value) ...)
(define (compiler-error pass msg . rest)
  (let* ((ctx (if (null? rest) '() (car rest)))
         (ctx-str (compiler-error-format-context ctx))
         (full (string-append "cast3c " pass ": " msg ctx-str)))
    (display (string-append "ERROR: " full))
    (newline)
    (error full)))
