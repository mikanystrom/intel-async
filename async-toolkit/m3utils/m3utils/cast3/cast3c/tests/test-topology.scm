;; test-topology.scm — Unit tests for cast3c-topology.scm
;;
;; Tests topology extraction and M3 code generation with a simple
;; 3-process pipeline (source -> buffer -> sink).
;;
;; Usage:
;;   (load "cast3/elaborate/src/test-topology.scm")
;;
;; April 15, 2026 -- Agent D

;; Load only the topology module (not full cspc, to keep tests fast).
;; The topology module needs cast3c-type-bit-width from cast3c.scm.
;; Define stubs for standalone testing.

;; Minimal stub for type width computation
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
;; Test flat-design: source -> buffer -> sink pipeline
;; ===================================================================

(define *test-pipeline-design*
  '(flat-design
     (process "Source" "T"
       (ports (port "R" + (nat-sugar-type (int-lit 8))))
       (chp (seq (send (ident "R") (int-lit 1))
                 (send (ident "R") (int-lit 2))
                 (send (ident "R") (int-lit 3)))))

     (process "Buffer" "T"
       (ports (port "L" - (nat-sugar-type (int-lit 8)))
              (port "R" + (nat-sugar-type (int-lit 8))))
       (chp (seq (var-decl "x" (nat-sugar-type (int-lit 8)))
                 (loop (seq (recv (ident "L") (ident "x"))
                            (send (ident "R") (ident "x")))))))

     (process "Sink" "T"
       (ports (port "L" - (nat-sugar-type (int-lit 8))))
       (chp (seq (var-decl "v" (nat-sugar-type (int-lit 8)))
                 (loop (recv (ident "L") (ident "v"))))))

     (process "BufPipeline" "T"
       (ports)
       (subcells
         (chan-decl "a" (channel-type (nat-sugar-type (int-lit 8))))
         (chan-decl "b" (channel-type (nat-sugar-type (int-lit 8))))
         (instance "src" (named-type "Source")
           (actuals (int-lit 8))
           (bindings (ident "a")))
         (instance "buf" (named-type "Buffer")
           (actuals (int-lit 8))
           (bindings (ident "a") (ident "b")))
         (instance "sink" (named-type "Sink")
           (actuals (int-lit 8))
           (bindings (ident "b")))))))

;; ===================================================================
;; Test 1: Topology extraction
;; ===================================================================

(define (test-extract)
  (display "=== Test 1: Topology extraction ===") (newline)
  (let ((topo (cast3c-extract-topology *test-pipeline-design*)))
    ;; Print the topology
    (cast3c-print-topology topo)

    ;; Verify system name
    (if (not (equal? (topo-name topo) "BufPipeline"))
        (error "FAIL: system name"))
    (display "  system name: PASS") (newline)

    ;; Verify channels
    (let ((chs (topo-channels topo)))
      (if (not (= (length chs) 2))
          (error "FAIL: expected 2 channels"))
      (if (not (equal? (tchan-name (car chs)) "a"))
          (error "FAIL: first channel name"))
      (if (not (= (tchan-width (car chs)) 8))
          (error "FAIL: first channel width"))
      (if (not (equal? (tchan-name (cadr chs)) "b"))
          (error "FAIL: second channel name"))
      (display "  channels: PASS") (newline))

    ;; Verify instances
    (let ((insts (topo-instances topo)))
      (if (not (= (length insts) 3))
          (error "FAIL: expected 3 instances"))

      ;; src
      (let ((src (car insts)))
        (if (not (equal? (tinst-name src) "src"))
            (error "FAIL: src name"))
        (if (not (equal? (tinst-proc-type src) "Source"))
            (error "FAIL: src proc type"))
        (if (not (= (length (tinst-bindings src)) 1))
            (error "FAIL: src bindings count"))
        (let ((b (car (tinst-bindings src))))
          (if (not (equal? (tbind-port b) "R"))
              (error "FAIL: src binding port"))
          (if (not (equal? (tbind-channel b) "a"))
              (error "FAIL: src binding channel"))))

      ;; buf
      (let ((buf (cadr insts)))
        (if (not (equal? (tinst-name buf) "buf"))
            (error "FAIL: buf name"))
        (if (not (= (length (tinst-bindings buf)) 2))
            (error "FAIL: buf bindings count")))

      ;; sink
      (let ((sink (caddr insts)))
        (if (not (equal? (tinst-name sink) "sink"))
            (error "FAIL: sink name"))
        (if (not (= (length (tinst-bindings sink)) 1))
            (error "FAIL: sink bindings count")))

      (display "  instances: PASS") (newline))

    ;; Verify no straps
    (if (not (null? (topo-straps topo)))
        (error "FAIL: expected no straps"))
    (display "  straps: PASS") (newline)

    topo))

;; ===================================================================
;; Test 2: M3 code generation
;; ===================================================================

(define (test-m3-gen)
  (display "=== Test 2: M3 code generation ===") (newline)
  (let* ((topo (cast3c-extract-topology *test-pipeline-design*))
         (mods '(("Source" . "m3__Source")
                 ("Buffer" . "m3__Buffer")
                 ("Sink"   . "m3__Sink")))
         (code (cast3c-emit-toplevel-m3 topo mods)))

    (display code)

    ;; Check key elements are present
    (define (check-contains label needle)
      (let loop ((i 0))
        (cond
          ((> i (- (string-length code) (string-length needle)))
           (display (string-append "  " label ": FAIL (not found)"))
           (newline)
           #f)
          ((let inner ((j 0))
             (cond
               ((= j (string-length needle)) #t)
               ((char=? (string-ref code (+ i j))
                        (string-ref needle j))
                (inner (+ j 1)))
               (else #f)))
           (display (string-append "  " label ": PASS"))
           (newline)
           #t)
          (else (loop (+ i 1))))))

    (check-contains "MODULE header" "MODULE BufPipeline EXPORTS Main")
    (check-contains "Scheduler import" "IMPORT CspCompiledScheduler1 AS Scheduler")
    (check-contains "process import" "IMPORT m3__Source")
    (check-contains "channel creation" "UInt8Chan.New")
    (check-contains "Build call" "m3__Source.Build")
    (check-contains "port binding" "R := a")
    (check-contains "SchedulingLoop" "Scheduler.SchedulingLoop")
    code))

;; ===================================================================
;; Test 3: Strap ports
;; ===================================================================

(define *test-strap-design*
  '(flat-design
     (process "Adder" "T"
       (ports (port "L" - (bits-type (int-lit 32)))
              (port "R" + (bits-type (int-lit 32)))
              (port "MODE" - (nat-sugar-type (int-lit 2))))
       (chp (skip)))

     (process "Top" "T"
       (ports)
       (subcells
         (chan-decl "c1" (channel-type (bits-type (int-lit 32))))
         (chan-decl "c2" (channel-type (bits-type (int-lit 32))))
         (instance "add1" (named-type "Adder")
           (actuals)
           (bindings (ident "c1") (ident "c2") (int-lit 1)))))))

(define (test-straps)
  (display "=== Test 3: Strap ports ===") (newline)
  (let ((topo (cast3c-extract-topology *test-strap-design*)))
    (cast3c-print-topology topo)

    ;; Should have 2 channel bindings and 1 strap
    (let ((inst (car (topo-instances topo))))
      (if (not (= (length (tinst-bindings inst)) 2))
          (error "FAIL: expected 2 bindings"))
      (display "  channel bindings: PASS") (newline))

    (if (not (= (length (topo-straps topo)) 1))
        (error "FAIL: expected 1 strap"))
    (let ((s (car (topo-straps topo))))
      (if (not (equal? (tstrap-inst s) "add1"))
          (error "FAIL: strap instance"))
      (if (not (equal? (tstrap-port s) "MODE"))
          (error "FAIL: strap port"))
      (if (not (= (tstrap-value s) 1))
          (error "FAIL: strap value"))
      (display "  strap port: PASS") (newline))

    topo))

;; ===================================================================
;; Test 4: Single-process wrapper
;; ===================================================================

(define (test-wrapper)
  (display "=== Test 4: Single-process wrapper ===") (newline)
  (let* ((proc-def '(process "Buffer" "T"
                      (ports (port "L" - (nat-sugar-type (int-lit 8)))
                             (port "R" + (nat-sugar-type (int-lit 8))))
                      (chp (seq (var-decl "x" (nat-sugar-type (int-lit 8)))
                                (loop (seq (recv (ident "L") (ident "x"))
                                           (send (ident "R") (ident "x"))))))))
         (wrapper (cast3c-build-single-process-sexp proc-def)))
    (display "  wrapper: ")
    (write wrapper)
    (newline)
    (if (not (eq? (car wrapper) 'cast3-file))
        (error "FAIL: wrapper not a cast3-file"))
    ;; wrapper is (cast3-file interface module) — find the module
    (let ((mod (let loop ((items (cdr wrapper)))
                 (cond ((null? items) #f)
                       ((and (pair? (car items)) (eq? (car (car items)) 'module))
                        (car items))
                       (else (loop (cdr items)))))))
      (if (not mod)
          (error "FAIL: no module in wrapper"))
      (if (not (eq? (car mod) 'module))
          (error "FAIL: not a module"))
      (if (not (equal? (cadr mod) "Buffer"))
          (error "FAIL: module name")))
    (display "  wrapper structure: PASS") (newline)))

;; ===================================================================
;; Run all tests
;; ===================================================================

(define (run-topology-tests)
  (test-extract)
  (newline)
  (test-m3-gen)
  (newline)
  (test-straps)
  (newline)
  (test-wrapper)
  (newline)
  (display "=== All topology tests passed ===") (newline))

(run-topology-tests)
