;; test-slack.scm — Unit tests for slack directive on channel declarations.
;;
;; Exercises the new (chan-decl name type (slack N)) form at the
;; topology level.  FCSP semantics (csp.tex §Slack):
;;   0 <= cS - cR <= Sigma
;; Default slack is 1 when omitted, matching cspc/src/cspbuild.scm.
;;
;; Usage:
;;   mscheme -e '(load "cast3/cast3c/tests/test-slack.scm")'
;;
;; April 15, 2026

;; Stubs for standalone testing (matches test-topology.scm pattern).
(define (cast3c-type-bit-width ty)
  (cond
    ((not (pair? ty)) 32)
    ((eq? (car ty) 'nat-sugar-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty)) 32))
    ((eq? (car ty) 'bits-type)
     (if (and (pair? (cadr ty)) (eq? (car (cadr ty)) 'int-lit))
         (cadr (cadr ty)) 32))
    ((eq? (car ty) 'bool-type) 1)
    (else 32)))

(load "cast3/cast3c/src/cast3c-topology.scm")

;; ===================================================================
;; Test harness
;; ===================================================================

(define pass 0)
(define fail 0)
(define (check name expected actual)
  (if (equal? expected actual)
      (set! pass (+ pass 1))
      (begin (set! fail (+ fail 1))
             (display "FAIL: ") (display name) (newline)
             (display "  expected: ") (write expected) (newline)
             (display "  actual:   ") (write actual) (newline))))

(define (check-true name val)
  (if val
      (set! pass (+ pass 1))
      (begin (set! fail (+ fail 1))
             (display "FAIL: ") (display name) (newline))))

(define (string-contains? haystack needle)
  (let ((hlen (string-length haystack))
        (nlen (string-length needle)))
    (let loop ((i 0))
      (cond
        ((> i (- hlen nlen)) #f)
        ((equal? (substring haystack i (+ i nlen)) needle) #t)
        (else (loop (+ i 1)))))))

;; ===================================================================
;; Test 1: default slack (no slack clause)
;; ===================================================================

(define *design-default*
  '(flat-design
     (process "Source" "T"
       (ports (port "R" + (nat-sugar-type (int-lit 8))))
       (chp (send (ident "R") (int-lit 1))))
     (process "Sink" "T"
       (ports (port "L" - (nat-sugar-type (int-lit 8))))
       (chp (recv (ident "L") (ident "v"))))
     (process "Top" "T"
       (ports)
       (subcells
         (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8))))
         (instance "src" (named-type "Source")
           (actuals) (bindings (ident "c")))
         (instance "snk" (named-type "Sink")
           (actuals) (bindings (ident "c")))))))

(let* ((topo (cast3c-extract-topology *design-default*))
       (chans (topo-channels topo)))
  (check "default: one channel" 1 (length chans))
  (check "default: slack = 1" 1 (tchan-slack (car chans))))

;; ===================================================================
;; Test 2: explicit slack 4
;; ===================================================================

(define *design-slack-4*
  '(flat-design
     (process "Source" "T"
       (ports (port "R" + (nat-sugar-type (int-lit 8))))
       (chp (send (ident "R") (int-lit 1))))
     (process "Sink" "T"
       (ports (port "L" - (nat-sugar-type (int-lit 8))))
       (chp (recv (ident "L") (ident "v"))))
     (process "Top" "T"
       (ports)
       (subcells
         (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8)))
                        (slack (int-lit 4)))
         (instance "src" (named-type "Source")
           (actuals) (bindings (ident "c")))
         (instance "snk" (named-type "Sink")
           (actuals) (bindings (ident "c")))))))

(let* ((topo (cast3c-extract-topology *design-slack-4*))
       (chans (topo-channels topo)))
  (check "slack 4: one channel" 1 (length chans))
  (check "slack 4: slack = 4" 4 (tchan-slack (car chans))))

;; ===================================================================
;; Test 3: slack 0 (slack-zero synchronous channel, FCSP §Slack)
;; ===================================================================

(define *design-slack-0*
  '(flat-design
     (process "Source" "T"
       (ports (port "R" + (nat-sugar-type (int-lit 8))))
       (chp (send (ident "R") (int-lit 1))))
     (process "Sink" "T"
       (ports (port "L" - (nat-sugar-type (int-lit 8))))
       (chp (recv (ident "L") (ident "v"))))
     (process "Top" "T"
       (ports)
       (subcells
         (chan-decl "c" (channel-type (nat-sugar-type (int-lit 8)))
                        (slack (int-lit 0)))
         (instance "src" (named-type "Source")
           (actuals) (bindings (ident "c")))
         (instance "snk" (named-type "Sink")
           (actuals) (bindings (ident "c")))))))

(let* ((topo (cast3c-extract-topology *design-slack-0*))
       (chans (topo-channels topo)))
  (check "slack 0: slack = 0" 0 (tchan-slack (car chans))))

;; ===================================================================
;; Test 4: mixed — two channels with different slack values
;; ===================================================================

(define *design-mixed*
  '(flat-design
     (process "A" "T"
       (ports (port "R" + (nat-sugar-type (int-lit 8))))
       (chp (send (ident "R") (int-lit 1))))
     (process "B" "T"
       (ports (port "L" - (nat-sugar-type (int-lit 8)))
              (port "R" + (nat-sugar-type (int-lit 8))))
       (chp (skip)))
     (process "C" "T"
       (ports (port "L" - (nat-sugar-type (int-lit 8))))
       (chp (recv (ident "L") (ident "v"))))
     (process "Top" "T"
       (ports)
       (subcells
         (chan-decl "a" (channel-type (nat-sugar-type (int-lit 8)))
                        (slack (int-lit 0)))
         (chan-decl "b" (channel-type (nat-sugar-type (int-lit 8)))
                        (slack (int-lit 8)))
         (instance "a1" (named-type "A") (actuals) (bindings (ident "a")))
         (instance "b1" (named-type "B") (actuals) (bindings (ident "a") (ident "b")))
         (instance "c1" (named-type "C") (actuals) (bindings (ident "b")))))))

(let* ((topo (cast3c-extract-topology *design-mixed*))
       (chans (topo-channels topo))
       ;; Channels are built with cons, so order is reversed; look up by name.
       (chan-a (let loop ((cs chans))
                 (if (null? cs) #f
                     (if (equal? (tchan-name (car cs)) "a") (car cs)
                         (loop (cdr cs))))))
       (chan-b (let loop ((cs chans))
                 (if (null? cs) #f
                     (if (equal? (tchan-name (car cs)) "b") (car cs)
                         (loop (cdr cs)))))))
  (check "mixed: two channels" 2 (length chans))
  (check "mixed: a slack" 0 (tchan-slack chan-a))
  (check "mixed: b slack" 8 (tchan-slack chan-b)))

;; ===================================================================
;; Test 5: generated M3 uses the slack value
;; ===================================================================

(let* ((topo (cast3c-extract-topology *design-slack-4*))
       (m3-text (cast3c-emit-toplevel-m3 topo '())))
  (check-true "M3 output contains 'slack := 4'"
              (string-contains? m3-text "slack := 4")))

(let* ((topo (cast3c-extract-topology *design-default*))
       (m3-text (cast3c-emit-toplevel-m3 topo '())))
  (check-true "default M3 output contains 'slack := 1'"
              (string-contains? m3-text "slack := 1")))

;; ===================================================================
;; Summary
;; ===================================================================

(display pass) (display "/") (display (+ pass fail)) (display " passed") (newline)
(if (> fail 0) (exit 1))
