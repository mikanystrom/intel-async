;;; marked-graph.scm — Marked-graph IR for CHP-to-RTL synthesis
;;;
;;; A marked graph is a restricted Petri net where every place has
;;; exactly one input transition and one output transition.  This
;;; restriction makes liveness and boundedness decidable in polynomial
;;; time (rank theorem: Commoner 1971, Murata 1989).
;;;
;;; The marked graph captures the concurrency structure of a CHP
;;; process: sequential composition is a chain, parallel composition
;;; is fork/join, channel rendezvous is a shared place, and loops
;;; are back-edges with tokens.
;;;
;;; Usage:
;;;   (load "marked-graph.scm")
;;;   (define mg (chp->marked-graph chp-body))
;;;   (mg-check-liveness mg)  ;; => #t or (not-live circuit)
;;;   (mg-print mg)

;; ===================================================================
;; 1. Data structure
;; ===================================================================
;;
;; A marked graph is: (marked-graph places transitions arcs marking)
;;   places:      alist of (id . props)
;;   transitions: alist of (id . label)
;;   arcs:        list of (from-id . to-id)
;;   marking:     alist of (place-id . token-count)

(define (mg-create)
  (list 'marked-graph '() '() '() '()))

(define (mg-places mg) (list-ref mg 1))
(define (mg-transitions mg) (list-ref mg 2))
(define (mg-arcs mg) (list-ref mg 3))
(define (mg-marking mg) (list-ref mg 4))

(define (mg-set-places! mg ps) (list-set! mg 1 ps))
(define (mg-set-transitions! mg ts) (list-set! mg 2 ts))
(define (mg-set-arcs! mg as) (list-set! mg 3 as))
(define (mg-set-marking! mg m) (list-set! mg 4 m))

;; list-set! polyfill (mutate the i-th element of a list)
(define (list-set! lst i v)
  (if (= i 0) (set-car! lst v)
      (list-set! (cdr lst) (- i 1) v)))

;; ===================================================================
;; 2. Construction operations
;; ===================================================================

(define *mg-id-counter* 0)

(define (mg-fresh-id prefix)
  (let ((id (string-append prefix (number->string *mg-id-counter*))))
    (set! *mg-id-counter* (+ *mg-id-counter* 1))
    id))

(define (mg-reset-ids!)
  (set! *mg-id-counter* 0))

(define (mg-add-place! mg id)
  (mg-set-places! mg (cons (cons id '()) (mg-places mg)))
  (mg-set-marking! mg (cons (cons id 0) (mg-marking mg)))
  id)

(define (mg-add-transition! mg id label)
  (mg-set-transitions! mg (cons (cons id label) (mg-transitions mg)))
  id)

(define (mg-add-arc! mg from-id to-id)
  (mg-set-arcs! mg (cons (cons from-id to-id) (mg-arcs mg))))

(define (mg-set-tokens! mg place-id count)
  (let ((entry (assoc place-id (mg-marking mg))))
    (if entry (set-cdr! entry count)
        (mg-set-marking! mg (cons (cons place-id count) (mg-marking mg))))))

(define (mg-get-tokens mg place-id)
  (let ((entry (assoc place-id (mg-marking mg))))
    (if entry (cdr entry) 0)))

;; ===================================================================
;; 3. Query operations
;; ===================================================================

;; Input places of a transition: places p where arc (p, t) exists
(define (mg-pre mg tid)
  (let loop ((arcs (mg-arcs mg)) (acc '()))
    (if (null? arcs) acc
        (let ((a (car arcs)))
          (if (string=? (cdr a) tid)
              (loop (cdr arcs) (cons (car a) acc))
              (loop (cdr arcs) acc))))))

;; Output places of a transition: places p where arc (t, p) exists
(define (mg-post mg tid)
  (let loop ((arcs (mg-arcs mg)) (acc '()))
    (if (null? arcs) acc
        (let ((a (car arcs)))
          (if (string=? (car a) tid)
              (loop (cdr arcs) (cons (cdr a) acc))
              (loop (cdr arcs) acc))))))

;; Source transition of a place: t where arc (t, p) exists
(define (mg-place-src mg pid)
  (let loop ((arcs (mg-arcs mg)))
    (if (null? arcs) #f
        (let ((a (car arcs)))
          (if (string=? (cdr a) pid) (car a)
              (loop (cdr arcs)))))))

;; Dest transition of a place: t where arc (p, t) exists
(define (mg-place-dst mg pid)
  (let loop ((arcs (mg-arcs mg)))
    (if (null? arcs) #f
        (let ((a (car arcs)))
          (if (string=? (car a) pid) (cdr a)
              (loop (cdr arcs)))))))

;; ===================================================================
;; 4. Firing
;; ===================================================================

(define (mg-enabled? mg tid)
  (let ((pre-places (mg-pre mg tid)))
    (let loop ((ps pre-places))
      (if (null? ps) #t
          (if (> (mg-get-tokens mg (car ps)) 0)
              (loop (cdr ps))
              #f)))))

(define (mg-fire! mg tid)
  (if (not (mg-enabled? mg tid))
      (error (string-append "mg-fire!: transition " tid " not enabled"))
      (begin
        ;; Remove one token from each input place
        (for-each
         (lambda (pid) (mg-set-tokens! mg pid (- (mg-get-tokens mg pid) 1)))
         (mg-pre mg tid))
        ;; Add one token to each output place
        (for-each
         (lambda (pid) (mg-set-tokens! mg pid (+ (mg-get-tokens mg pid) 1)))
         (mg-post mg tid)))))

;; ===================================================================
;; 5. Liveness check (rank theorem)
;; ===================================================================
;;
;; A marked graph is live and bounded iff every directed circuit
;; has at least one token.
;;
;; Algorithm: DFS from each transition, follow arcs through places
;; and transitions, detect back-edges (circuits).  For each circuit
;; found, sum the tokens on its places.

(define (mg-check-liveness mg)
  ;; Find all elementary circuits and check each has >= 1 token.
  ;; Simple approach: for each transition, DFS forward through the
  ;; graph; if we reach the starting transition again, we found a
  ;; circuit.  Collect the places on the circuit and sum tokens.
  (let ((all-live #t)
        (bad-circuits '()))
    (for-each
     (lambda (t-entry)
       (let ((start-tid (car t-entry)))
         ;; DFS from start-tid, tracking visited transitions and path places
         (let dfs ((tid start-tid) (path-places '()) (visited '()) (first #t))
           (if (and (not first) (string=? tid start-tid))
               ;; Found a circuit: check tokens on path-places
               (let ((token-sum
                      (apply + (map (lambda (pid) (mg-get-tokens mg pid))
                                    path-places))))
                 (if (= token-sum 0)
                     (begin
                       (set! all-live #f)
                       (set! bad-circuits
                             (cons (list 'circuit path-places 0) bad-circuits)))))
               ;; Continue DFS if not already visited
               (if (and (not first) (member tid visited))
                   #f  ;; already visited, not a circuit back to start
                   (let ((out-places (mg-post mg tid)))
                     (for-each
                      (lambda (pid)
                        (let ((next-tid (mg-place-dst mg pid)))
                          (if next-tid
                              (dfs next-tid (cons pid path-places)
                                   (cons tid visited) #f))))
                      out-places)))))))
     (mg-transitions mg))
    (if all-live
        (list 'live)
        (cons 'not-live bad-circuits))))

;; ===================================================================
;; 6. CHP → Marked Graph translator (sequential + loop only)
;; ===================================================================

;; Translate a CHP body to a marked graph.
;; Returns: (mg entry-place exit-place)
;; where entry-place has the initial token.
(define (chp->marked-graph chp-body)
  (mg-reset-ids!)
  (let ((mg (mg-create)))
    (let* ((result (chp-translate! mg chp-body))
           (entry (car result))
           (exit  (cadr result)))
      (mg-set-tokens! mg entry 1)
      (list mg entry exit))))

;; Translate one CHP statement, returning (entry-place exit-place)
(define (chp-translate! mg stmt)
  (cond
    ((not (pair? stmt)) (list (mg-add-place! mg (mg-fresh-id "p")) "??"))

    ((eq? (car stmt) 'seq)
     ;; Sequential: chain of sub-translations
     (let ((stmts (cdr stmt)))
       (if (null? stmts)
           (let ((p (mg-add-place! mg (mg-fresh-id "p"))))
             (list p p))
           (let loop ((ss stmts) (prev-exit #f) (first-entry #f))
             (if (null? ss)
                 (list first-entry prev-exit)
                 (let* ((result (chp-translate! mg (car ss)))
                       (entry (car result))
                       (exit  (cadr result)))
                   (if prev-exit
                       (begin
                         (mg-merge-places! mg prev-exit entry)
                         (loop (cdr ss) exit (or first-entry prev-exit)))
                       (loop (cdr ss) exit (or first-entry entry)))))))))

    ((eq? (car stmt) 'send)
     ;; Send: one transition
     (let* ((port-name (if (and (pair? (cadr stmt)) (eq? (car (cadr stmt)) 'ident))
                           (cadr (cadr stmt)) "?"))
            (p-in  (mg-add-place! mg (mg-fresh-id "p")))
            (t     (mg-add-transition! mg (mg-fresh-id "t")
                     (string-append "send:" port-name)))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-add-arc! mg p-in t)
       (mg-add-arc! mg t p-out)
       (list p-in p-out)))

    ((eq? (car stmt) 'recv)
     ;; Recv: one transition
     (let* ((port-name (if (and (pair? (cadr stmt)) (eq? (car (cadr stmt)) 'ident))
                           (cadr (cadr stmt)) "?"))
            (var-name  (if (and (pair? (caddr stmt)) (eq? (car (caddr stmt)) 'ident))
                           (cadr (caddr stmt)) "?"))
            (p-in  (mg-add-place! mg (mg-fresh-id "p")))
            (t     (mg-add-transition! mg (mg-fresh-id "t")
                     (string-append "recv:" port-name "->" var-name)))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-add-arc! mg p-in t)
       (mg-add-arc! mg t p-out)
       (list p-in p-out)))

    ((eq? (car stmt) 'assign)
     ;; Assign: one transition
     (let* ((lhs-name (if (and (pair? (cadr stmt)) (eq? (car (cadr stmt)) 'ident))
                          (cadr (cadr stmt)) "?"))
            (p-in  (mg-add-place! mg (mg-fresh-id "p")))
            (t     (mg-add-transition! mg (mg-fresh-id "t")
                     (string-append "assign:" lhs-name)))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-add-arc! mg p-in t)
       (mg-add-arc! mg t p-out)
       (list p-in p-out)))

    ((eq? (car stmt) 'loop)
     ;; Loop: translate body, add back-edge with token
     (let* ((result (chp-translate! mg (cadr stmt)))
            (entry (car result))
            (exit  (cadr result))
            (t-back (mg-add-transition! mg (mg-fresh-id "t") "loop-back"))
            (p-back (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-add-arc! mg exit t-back)
       (mg-add-arc! mg t-back p-back)
       (mg-merge-places! mg entry p-back)
       (mg-set-tokens! mg entry 1)
       (list entry exit)))

    ;; Skip, var-decl: passthrough (no transition)
    ((memq (car stmt) '(skip var-decl var-decl-init ghost-var-decl
                        ghost-var-decl-init ghost-assign print assert))
     (let ((p (mg-add-place! mg (mg-fresh-id "p"))))
       (list p p)))

    (else
     ;; Unknown: create a placeholder
     (let* ((p-in (mg-add-place! mg (mg-fresh-id "p")))
            (t (mg-add-transition! mg (mg-fresh-id "t")
                  (string-append "?:" (symbol->string (car stmt)))))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-add-arc! mg p-in t)
       (mg-add-arc! mg t p-out)
       (list p-in p-out)))))

;; Merge two places: redirect all arcs from/to p2 to point to p1,
;; then remove p2.  Tokens from p2 are added to p1.
(define (mg-merge-places! mg p1 p2)
  (if (string=? p1 p2) #f  ;; same place, nothing to do
      (begin
        ;; Redirect arcs
        (mg-set-arcs! mg
          (map (lambda (a)
                 (cons (if (string=? (car a) p2) p1 (car a))
                       (if (string=? (cdr a) p2) p1 (cdr a))))
               (mg-arcs mg)))
        ;; Transfer tokens
        (mg-set-tokens! mg p1 (+ (mg-get-tokens mg p1) (mg-get-tokens mg p2)))
        ;; Remove p2 from places and marking
        (mg-set-places! mg (filter (lambda (e) (not (string=? (car e) p2)))
                                   (mg-places mg)))
        (mg-set-marking! mg (filter (lambda (e) (not (string=? (car e) p2)))
                                    (mg-marking mg))))))

;; filter polyfill
(define (filter pred lst)
  (cond ((null? lst) '())
        ((pred (car lst)) (cons (car lst) (filter pred (cdr lst))))
        (else (filter pred (cdr lst)))))

;; ===================================================================
;; 7. Display
;; ===================================================================

(define (mg-print mg)
  (display "=== Marked Graph ===") (newline)
  (display "Places:") (newline)
  (for-each (lambda (p)
    (display (string-append "  " (car p)
               " [tokens=" (number->string (mg-get-tokens mg (car p))) "]"))
    (newline))
    (mg-places mg))
  (display "Transitions:") (newline)
  (for-each (lambda (t)
    (display (string-append "  " (car t) " (" (cdr t) ")"))
    (newline))
    (mg-transitions mg))
  (display "Arcs:") (newline)
  (for-each (lambda (a)
    (display (string-append "  " (car a) " -> " (cdr a)))
    (newline))
    (mg-arcs mg))
  (display "Liveness: ")
  (let ((result (mg-check-liveness mg)))
    (display (car result))
    (newline)
    (if (eq? (car result) 'not-live)
        (for-each (lambda (c)
          (display "  dead circuit: ")
          (display (cadr c))
          (newline))
          (cdr result)))))

(display "marked-graph.scm loaded.") (newline)
