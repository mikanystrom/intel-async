;; test-multi-elab.scm
;; Load a flat-design from a file (produced by cast3c) and run
;; through the interpreter. The flat-design has multiple leaf
;; processes; we extract their CHP bodies and run them as sprocs.
;;
;; The trick: we map subcell channel bindings to the actual port
;; names used inside each process, so rendezvous can match.
;;
;; For buf_pipeline:
;;   src.R bound to 'a' channel — rename src's R port use to 'a'
;;   buf.L bound to 'a' — rename buf's L use to 'a'
;;   buf.R bound to 'b' — rename buf's R use to 'b'
;;   sink.L bound to 'b' — rename sink's L use to 'b'

(load "cast3/elaborate/src/interp.scm")

;; Find a block by tag
(define (find-block-tag tag blocks)
  (cond
   ((null? blocks) #f)
   ((and (pair? (car blocks)) (eq? (car (car blocks)) tag))
    (car blocks))
   (else (find-block-tag tag (cdr blocks)))))

;; Get chp body from a process record
(define (get-chp proc)
  (let ((b (find-block-tag 'chp (cddddr proc))))
    (if b (cons 'seq (cdr b)) '(skip))))

;; Get subcells block
(define (get-subcells proc)
  (find-block-tag 'subcells (cddddr proc)))

;; Find process by name in flat-design
(define (find-proc-by-name name procs)
  (cond
   ((null? procs) #f)
   ((and (pair? (car procs)) (eq? (car (car procs)) 'process)
         (equal? (cadr (car procs)) name))
    (car procs))
   (else (find-proc-by-name name (cdr procs)))))

;; Substitute port names with channel names in a CHP body.
;; port-map: ((port-name . chan-name) ...)
(define (subst-ports body port-map)
  (cond
   ((not (pair? body)) body)
   ((eq? (car body) 'ident)
    (let ((p (assoc (cadr body) port-map)))
      (if p `(ident ,(cdr p)) body)))
   (else
    (cons (car body) (map (lambda (x) (subst-ports x port-map)) (cdr body))))))

;; Build a port-map for an instance from the subcells block
;; Returns ((port-name . channel-name) ...)
(define (port-map-for-instance inst-name top-proc procs)
  (let* ((subcells (get-subcells top-proc))
         (items (if subcells (cdr subcells) '())))
    (let loop ((xs items))
      (cond
       ((null? xs) '())
       ((and (pair? (car xs)) (eq? (car (car xs)) 'instance)
             (equal? (cadr (car xs)) inst-name))
        ;; Get bindings (channel names) and look up port names from
        ;; the instantiated process
        (let* ((inst (car xs))
               (bindings-clause (car (cddddr inst)))
               (chan-names (map (lambda (b)
                                  (if (and (pair? b) (eq? (car b) 'ident))
                                      (cadr b) #f))
                                (cdr bindings-clause)))
               ;; Get the inst's process to find port names
               (inst-proc (find-proc-by-name inst-name procs))
               (port-info (if inst-proc (cadddr inst-proc) #f))
               (port-names (if (and port-info (eq? (car port-info) 'ports))
                               (map (lambda (p)
                                      (if (and (pair? p) (eq? (car p) 'port))
                                          (cadr p) #f))
                                    (cdr port-info))
                               '())))
          (let pair-loop ((ps port-names) (cs chan-names) (acc '()))
            (cond
             ((or (null? ps) (null? cs)) (reverse acc))
             (else
              (pair-loop (cdr ps) (cdr cs)
                         (cons (cons (car ps) (car cs)) acc)))))))
       (else (loop (cdr xs)))))))

;; Main: load flat-design from file, run multi-process
(define (run-flat-design path top-name max-steps)
  (display (string-append "Loading flat-design from " path "")) (newline)
  (let* ((sexp (call-with-input-file path (lambda (p) (read p))))
         (procs (cdr sexp))   ; skip 'flat-design tag
         (top-proc (find-proc-by-name top-name procs)))
    (if (not top-proc)
        (error (string-append "Top process not found: " top-name))
        (let* ((subcells (get-subcells top-proc))
               (items (if subcells (cdr subcells) '()))
               ;; Get instance names from top's subcells
               (inst-names
                (let loop ((xs items) (acc '()))
                  (cond
                   ((null? xs) (reverse acc))
                   ((and (pair? (car xs))
                         (eq? (car (car xs)) 'instance))
                    (loop (cdr xs) (cons (cadr (car xs)) acc)))
                   (else (loop (cdr xs) acc)))))
               ;; Build sprocs for each instance, with port substitution
               (sprocs
                (map (lambda (name)
                       (let* ((proc (find-proc-by-name name procs))
                              (body (if proc (get-chp proc) '(skip)))
                              (pmap (port-map-for-instance name top-proc procs))
                              (rewired (subst-ports body pmap)))
                         (display (string-append "  proc " name ": ports->chans "))
                         (write pmap) (newline)
                         (make-sproc name rewired)))
                     inst-names)))
          (display (string-append "Running " (number->string (length sprocs))
                                  " processes")) (newline)
          (run-multi-process sprocs max-steps)
          (newline) (display "=== Final state ===") (newline)
          (for-each (lambda (sp)
                      (display (string-append "  [" (sproc-name sp) "] "
                                              (symbol->string (sproc-status sp))))
                      (newline))
                    sprocs)))))

(display "Loaded test-multi-elab.scm") (newline)
(display "Use: (run-flat-design \"path\" \"TopName\" max-steps)") (newline)
