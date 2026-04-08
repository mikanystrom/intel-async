; Copyright (c) 2026 Mika Nystrom.  All rights reserved.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; extract-sv-lean.scm — Extract Lean RTL model from svfe S-expression
;;
;; Reads the S-expression produced by `svfe --scm --no-lines` on a
;; synthesized SystemVerilog module and emits a Lean 4 source file
;; that defines an RTLModule and its FSM behavior.
;;
;; svfe S-expression format (for the elastic-channel subset):
;;
;;   (module Name ()
;;     (ports (port input logic (id clk)) ...)
;;     (typedef (enum (logic) S0 S1) state_t)
;;     (decl state_t (id state_r) (id state_n))
;;     (decl (logic [7:0]) (id x_r) (id x_n))
;;     (always_comb (begin stmt ...))
;;     (always_ff (sens ...) (begin stmt ...)))
;;
;; Main entry: (extract-sv-to-lean sexp output-path)
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define NL (string #\newline))

;; ===================================================================
;; S-expression analysis: extract structure from svfe output
;; ===================================================================

;; Get module name
(define (sv-module-name sexp) (cadr sexp))

;; Get port list: ((name dir width) ...)
(define (sv-extract-ports sexp)
  (let ((ports-clause (find-tagged 'ports (cdddr sexp))))
    (if (not ports-clause) '()
        (let loop ((ps (cdr ports-clause)) (acc '()))
          (if (null? ps) (reverse acc)
              (let* ((p (car ps))
                     ;; p = (port input logic [W:0] (id name))
                     ;; or (port input logic (id name))
                     (dir (cadr p))
                     (name-id (find-id p))
                     (raw-name (if name-id (cadr name-id) "?"))
                     (name (if (symbol? raw-name) (symbol->string raw-name)
                               (if (string? raw-name) raw-name "?")))
                     (width (extract-port-width p)))
                (loop (cdr ps)
                      (cons (list name (symbol->string dir) width) acc))))))))

;; Extract width from port declaration
;; (port input logic [7:0] (id L_data))  → 8
;; (port input logic (id clk))           → 1
(define (extract-port-width p)
  (let loop ((items (cddr p)))  ;; skip 'port' and direction
    (cond
     ((null? items) 1)
     ((and (pair? (car items)) (eq? (car (car items)) 'id)) 1)
     ((symbol? (car items))
      ;; might be 'logic' or '[7:0]' encoded as symbol
      (let ((s (symbol->string (car items))))
        (if (and (> (string-length s) 0)
                 (char=? (string-ref s 0) #\[))
            ;; Parse [N:0] → N+1
            (let ((colon (string-index s #\:)))
              (if colon
                  (+ 1 (string->number (substring s 1 colon)))
                  1))
            (loop (cdr items)))))
     (else (loop (cdr items))))))

;; Find (id name) in a list
(define (find-id lst)
  (cond
   ((null? lst) #f)
   ((and (pair? (car lst)) (eq? (car (car lst)) 'id)) (car lst))
   (else (find-id (cdr lst)))))

;; Find a tagged element in a list: (tag ...)
(define (find-tagged tag lst)
  (cond
   ((null? lst) #f)
   ((and (pair? (car lst)) (eq? (car (car lst)) tag)) (car lst))
   (else (find-tagged tag (cdr lst)))))

;; string-index: find position of char in string
(define (string-index s ch)
  (let loop ((i 0))
    (cond
     ((>= i (string-length s)) #f)
     ((char=? (string-ref s i) ch) i)
     (else (loop (+ i 1))))))

;; ===================================================================
;; Extract state enum
;; ===================================================================

;; Find (typedef (enum ...) state_t)
(define (sv-extract-state-enum sexp)
  (let loop ((items (cdddr sexp)))
    (cond
     ((null? items) #f)
     ((and (pair? (car items))
           (eq? (car (car items)) 'typedef))
      (let* ((td (car items))
             ;; (typedef (enum (logic) S0 S1 ...) state_t)
             (enum-clause (cadr td))
             (type-name (caddr td)))
        (if (and (pair? enum-clause) (eq? (car enum-clause) 'enum))
            (let ((states (let sloop ((es (cddr enum-clause)) (acc '()))
                            (if (null? es) (reverse acc)
                                (if (symbol? (car es))
                                    (sloop (cdr es) (cons (symbol->string (car es)) acc))
                                    (sloop (cdr es) acc))))))
              (list (if (symbol? type-name) (symbol->string type-name) type-name)
                    states))
            (loop (cdr items)))))
     (else (loop (cdr items))))))

;; ===================================================================
;; Extract register declarations
;; ===================================================================

;; Find (decl type (id name1) (id name2) ...)
;; Filter for _r registers (skip _n, state)
(define (sv-extract-registers sexp)
  (let loop ((items (cdddr sexp)) (acc '()))
    (if (null? items) (reverse acc)
        (let ((item (car items)))
          (if (and (pair? item) (eq? (car item) 'decl))
              (let* ((type-spec (cadr item))
                     (width (extract-decl-width type-spec))
                     (ids (filter (lambda (x)
                                    (and (pair? x) (eq? (car x) 'id)))
                                  (cddr item)))
                     ;; Keep only _r registers (not _n, not state)
                     (reg-names (filter
                                 (lambda (name)
                                   (and (string-suffix? name "_r")
                                        (not (string=? name "state_r"))))
                                 (map (lambda (id) (symbol->string (cadr id))) ids))))
                (loop (cdr items)
                      (append acc
                              (map (lambda (n) (list n width)) reg-names))))
              (loop (cdr items) acc))))))

;; Extract width from a type specifier
;; (logic [7:0]) → 8, (logic) → 1, state_t → 1
(define (extract-decl-width type-spec)
  (cond
   ((symbol? type-spec) 1)  ;; named type like state_t
   ((not (pair? type-spec)) 1)
   (else
    (let loop ((items (cdr type-spec)))
      (cond
       ((null? items) 1)
       ((symbol? (car items))
        (let ((s (symbol->string (car items))))
          (if (and (> (string-length s) 0)
                   (char=? (string-ref s 0) #\[))
              (let ((colon (string-index s #\:)))
                (if colon
                    (+ 1 (string->number (substring s 1 colon)))
                    1))
              (loop (cdr items)))))
       (else (loop (cdr items))))))))

;; string-suffix? check
(define (string-suffix? s suffix)
  (let ((slen (string-length s))
        (xlen (string-length suffix)))
    (and (>= slen xlen)
         (string=? (substring s (- slen xlen) slen) suffix))))

;; ===================================================================
;; Extract always_ff: reset values
;; ===================================================================

(define (sv-extract-reset-values sexp)
  ;; Find the always_ff block, extract the reset branch
  (let ((aff (find-tagged 'always_ff (cdddr sexp))))
    (if (not aff) '()
        ;; (always_ff (sens ...) (begin (if (! rst_n) (begin reset...) (begin normal...))))
        (let* ((body (caddr aff))  ;; the (begin ...)
               (if-stmt (and (pair? body) (pair? (cdr body))
                             (find-tagged 'if (cdr body)))))
          (if (not if-stmt) '()
              ;; (if (! rst_n) (begin reset-stmts...) (begin normal-stmts...))
              (let ((reset-block (caddr if-stmt)))
                (if (and (pair? reset-block) (eq? (car reset-block) 'begin))
                    (let loop ((stmts (cdr reset-block)) (acc '()))
                      (if (null? stmts) (reverse acc)
                          (let ((s (car stmts)))
                            (if (and (pair? s) (eq? (car s) '<=))
                                (let* ((lhs (cadr s))
                                       (rhs (caddr s))
                                       (name (if (and (pair? lhs) (eq? (car lhs) 'id))
                                                 (symbol->string (cadr lhs))
                                                 "?"))
                                       (val (sv-literal-to-nat rhs)))
                                  (loop (cdr stmts)
                                        (cons (list name val) acc)))
                                (loop (cdr stmts) acc)))))
                    '())))))))

;; Convert svfe literal to a Nat value
;; :0 → 0, 1:b0 → 0, 1:b1 → 1, 8:b0 → 0, (id S0) → "S0"
(define (sv-literal-to-nat lit)
  (cond
   ((number? lit) lit)
   ((symbol? lit)
    (let ((s (symbol->string lit)))
      (cond
       ;; :0 → 0
       ((string=? s ":0") 0)
       ;; N:bV or N:dV format
       ((string-index s #\:)
        (let* ((colon (string-index s #\:))
               (fmt (string-ref s (+ colon 1)))
               (val-str (substring s (+ colon 2) (string-length s))))
          (cond
           ((char=? fmt #\b) (string->number val-str 2))
           ((char=? fmt #\d) (string->number val-str))
           ((char=? fmt #\h) (string->number val-str 16))
           (else 0))))
       (else 0))))
   ((and (pair? lit) (eq? (car lit) 'id))
    ;; State name reference — return as string
    (symbol->string (cadr lit)))
   (else 0)))

;; string->number with optional radix (mscheme may not have this)
;; Fallback to decimal if radix not supported
(define (string->number-radix s radix)
  (string->number s))


;; ===================================================================
;; Group ports into elastic channels
;; ===================================================================

;; From the flat port list, group into elastic channels.
;; Pattern: X_valid, X_data, X_ready → elastic port X
(define (group-elastic-ports port-list)
  (let ((channels '()))
    ;; Find all _valid ports
    (for-each
     (lambda (p)
       (let ((name (car p))
             (dir (cadr p)))
         (if (string-suffix? name "_valid")
             (let* ((base (substring name 0 (- (string-length name) 6)))
                    (data-port (find-port (string-append base "_data") port-list))
                    (ready-port (find-port (string-append base "_ready") port-list))
                    (data-width (if data-port (caddr data-port) 1))
                    (port-dir (if (string=? dir "input") "input" "output")))
               (set! channels
                     (cons (list base port-dir data-width) channels))))))
     port-list)
    (reverse channels)))

(define (find-port name port-list)
  (cond
   ((null? port-list) #f)
   ((string=? (car (car port-list)) name) (car port-list))
   (else (find-port name (cdr port-list)))))


;; ===================================================================
;; Lean emitter
;; ===================================================================

(define (emit-rtl-lean mod-name elastic-ports state-enum registers reset-values)
  (let* ((state-names (cadr state-enum))
         (init-state (if (null? state-names) "S0" (car state-names)))
         ;; Filter reset values for registers only (not state_r)
         (reg-resets (filter (lambda (rv)
                               (and (string-suffix? (car rv) "_r")
                                    (not (string=? (car rv) "state_r"))))
                             reset-values)))

    (string-append
     "-- Auto-generated by extract-sv-lean.scm from svfe output" NL
     "-- Do not edit." NL
     "import Cast3.RTL" NL
     NL
     "open Cast3.RTL" NL
     NL

     ;; State enum as inductive type
     "inductive " mod-name "State where" NL
     (apply string-append
            (map (lambda (s) (string-append "  | " s NL)) state-names))
     "  deriving Repr, BEq, Inhabited" NL
     NL

     ;; Module definition
     "def " mod-name "Module : RTLModule where" NL
     "  name := " (lean-str mod-name) NL
     "  ports := [" NL
     (emit-elastic-port-list elastic-ports)
     "  ]" NL
     "  stateEnum := { name := " (lean-str "state_t")
     ", states := " (emit-string-list state-names) " }" NL
     "  registers := [" NL
     (emit-register-list registers)
     "  ]" NL
     "  initState := " (lean-str init-state) NL
     "  initRegs := " (emit-init-regs reg-resets) NL
     NL

     ;; Initial RegState
     "def " mod-name "InitState : RegState where" NL
     "  fsm := " (lean-str init-state) NL
     "  regs := " (emit-init-regs reg-resets) NL
     NL)))

(define (lean-str s) (string-append "\"" s "\""))

(define (emit-string-list ss)
  (string-append "["
   (let loop ((xs ss) (first? #t))
     (if (null? xs) "]"
         (string-append (if first? "" ", ")
                        (lean-str (car xs))
                        (loop (cdr xs) #f))))))

(define (emit-elastic-port-list ports)
  (apply string-append
         (map (lambda (p)
                (let ((name (car p))
                      (dir (cadr p))
                      (width (caddr p)))
                  (string-append
                   "    { name := " (lean-str name)
                   ", dir := PortDir." dir
                   ", dataWidth := " (number->string width)
                   " }" NL)))
              ports)))

(define (emit-register-list regs)
  (apply string-append
         (map (lambda (r)
                (let ((name (car r))
                      (width (cadr r)))
                  (string-append
                   "    { name := " (lean-str name)
                   ", width := " (number->string width)
                   " }" NL)))
              regs)))

(define (emit-init-regs resets)
  (string-append "["
   (let loop ((rs resets) (first? #t))
     (if (null? rs) "]"
         (let* ((rv (car rs))
                (name (car rv))
                (val (cadr rv)))
           (string-append (if first? "" ", ")
                          "(" (lean-str name) ", " (number->string (if (number? val) val 0)) ")"
                          (loop (cdr rs) #f)))))))


;; ===================================================================
;; Main entry point
;; ===================================================================

(define (extract-sv-to-lean sexp output-path)
  (let* ((mod-name (symbol->string (sv-module-name sexp)))
         (ports (sv-extract-ports sexp))
         (elastic (group-elastic-ports ports))
         (state-enum (sv-extract-state-enum sexp))
         (registers (sv-extract-registers sexp))
         (reset-values (sv-extract-reset-values sexp))
         (lean-code (emit-rtl-lean mod-name elastic
                                   (or state-enum '("state_t" ("S0")))
                                   registers reset-values)))
    (call-with-output-file output-path
      (lambda (p) (display lean-code p)))
    (display (string-append "Wrote " output-path NL))))

;; Convenience: read svfe sexp from file and extract
(define (extract-sv-file sexp-path output-path)
  (let ((sexp (call-with-input-file sexp-path (lambda (p) (read p)))))
    (extract-sv-to-lean sexp output-path)))

;; filter (may already be defined)
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))
