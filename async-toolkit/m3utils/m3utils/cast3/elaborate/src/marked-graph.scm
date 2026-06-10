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

;; Map from transition ID to the original CHP statement that produced it.
;; Populated during chp-translate!, used by emit-mg-fsm to recover
;; send values, recv variables, and assign expressions.
(define *mg-stmts* '())

(define (mg-reset-stmts!)
  (set! *mg-stmts* '()))

(define (mg-store-stmt! tid stmt)
  (set! *mg-stmts* (cons (cons tid stmt) *mg-stmts*)))

(define (mg-get-stmt tid)
  (let ((entry (assoc tid *mg-stmts*)))
    (if entry (cdr entry) #f)))

;; Translate a CHP body to a marked graph.
;; Returns: (mg entry-place exit-place)
;; where entry-place has the initial token.
(define (chp->marked-graph chp-body)
  (mg-reset-ids!)
  (mg-reset-stmts!)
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

    ((memq (car stmt) '(seq sequence))
     ;; Sequential: chain sub-translations, but detect independent
     ;; consecutive statements and fork them (parallel scheduling).
     ;; Two consecutive stmts are independent if the second doesn't
     ;; read any variable the first writes (recv writes its var).
     (let ((stmts (cdr stmt)))
       (if (null? stmts)
           (let ((p (mg-add-place! mg (mg-fresh-id "p"))))
             (list p p))
           ;; Group consecutive independent statements for parallel execution
           (let* ((groups (group-independent-stmts stmts))
                  ;; Translate each group
                  (results
                   (map (lambda (group)
                          (if (= (length group) 1)
                              ;; Single statement: normal translation
                              (chp-translate! mg (car group))
                              ;; Multiple independent: fork/join
                              (chp-translate-fork! mg group)))
                        groups)))
             ;; Chain the group results
             (let chain ((rs results) (prev-exit #f) (first-entry #f))
               (if (null? rs)
                   (list first-entry prev-exit)
                   (let* ((entry (car (car rs)))
                          (exit  (cadr (car rs))))
                     (if prev-exit
                         (begin (mg-merge-places! mg prev-exit entry)
                                (chain (cdr rs) exit (or first-entry prev-exit)))
                         (chain (cdr rs) exit (or first-entry entry))))))))))

    ((send? stmt)
     ;; Send: one transition
     (let* ((port-name (if (id? (send-port stmt))
                           (symbol->string (id-name (send-port stmt))) "?"))
            (p-in  (mg-add-place! mg (mg-fresh-id "p")))
            (t     (mg-add-transition! mg (mg-fresh-id "t")
                     (string-append "send:" port-name)))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-store-stmt! t stmt)
       (mg-add-arc! mg p-in t)
       (mg-add-arc! mg t p-out)
       (list p-in p-out)))

    ((recv? stmt)
     ;; Recv: one transition
     (let* ((port-name (if (id? (recv-port stmt))
                           (symbol->string (id-name (recv-port stmt))) "?"))
            (var-name  (if (id? (recv-var stmt))
                           (symbol->string (id-name (recv-var stmt))) "?"))
            (p-in  (mg-add-place! mg (mg-fresh-id "p")))
            (t     (mg-add-transition! mg (mg-fresh-id "t")
                     (string-append "recv:" port-name "->" var-name)))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-store-stmt! t stmt)
       (mg-add-arc! mg p-in t)
       (mg-add-arc! mg t p-out)
       (list p-in p-out)))

    ((assign? stmt)
     ;; Assign: one transition
     (let* ((lhs-name (if (id? (assign-lhs stmt))
                          (symbol->string (id-name (assign-lhs stmt))) "?"))
            (p-in  (mg-add-place! mg (mg-fresh-id "p")))
            (t     (mg-add-transition! mg (mg-fresh-id "t")
                     (string-append "assign:" lhs-name)))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-store-stmt! t stmt)
       (mg-add-arc! mg p-in t)
       (mg-add-arc! mg t p-out)
       (list p-in p-out)))

    ((memq (car stmt) '(do nondet-do))
     ;; Do-loop: translate body, add back-edge with token
     (let* ((result (chp-translate! mg (car (do-guards stmt))))
            (entry (car result))
            (exit  (cadr result))
            (t-back (mg-add-transition! mg (mg-fresh-id "t") "loop-back"))
            (p-back (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-add-arc! mg exit t-back)
       (mg-add-arc! mg t-back p-back)
       (mg-merge-places! mg entry p-back)
       (mg-set-tokens! mg entry 1)
       (list entry exit)))

    ;; Selection (sel, det-sel, simple-if): model as a single transition
    ;; with worst-case latency.  Guard evaluation + one branch body
    ;; all happen in one "selection" transition.
    ;; The guards' sub-statements (sends/recvs inside branches) are
    ;; NOT modeled as separate transitions — the selection is atomic.
    ((memq (car stmt) '(sel det-sel ndet-sel simple-if))
     (let* ((p-in  (mg-add-place! mg (mg-fresh-id "p")))
            (t-sel (mg-add-transition! mg (mg-fresh-id "t")
                     (string-append "sel:" (number->string (length (cdr stmt))) "arms")))
            (p-out (mg-add-place! mg (mg-fresh-id "p"))))
       (mg-store-stmt! t-sel stmt)
       (mg-add-arc! mg p-in t-sel)
       (mg-add-arc! mg t-sel p-out)
       (list p-in p-out)))

    ;; chp-block: unwrap and recurse
    ((memq (car stmt) '(chp-block sequence))
     (if (pair? (cdr stmt))
         (chp-translate! mg (if (> (length (cdr stmt)) 1)
                                (cons 'sequence (cdr stmt))
                                (cadr stmt)))
         (let ((p (mg-add-place! mg (mg-fresh-id "p"))))
           (list p p))))

    ;; Skip, var-decl, pragma: passthrough (no transition)
    ((memq (car stmt) '(skip var-decl var-decl-init ghost-var-decl
                        ghost-var-decl-init ghost-assign print assert pragma))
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

;; Group consecutive independent statements for parallel scheduling.
;; Two statements are independent if they access different variables.
;; Returns: list of groups, where each group is a list of statements.
(define (group-independent-stmts stmts)
  (if (null? stmts) '()
      (let loop ((rest (cdr stmts))
                 (cur-group (list (car stmts)))
                 (cur-writes (stmt-writes (car stmts)))
                 (acc '()))
        (if (null? rest)
            (reverse (cons (reverse cur-group) acc))
            (let* ((s (car rest))
                   (s-reads (stmt-reads s))
                   (s-writes (stmt-writes s)))
              ;; Independent if s doesn't read anything cur-group writes
              ;; AND cur-group doesn't read anything s writes
              (if (and (not (any-common? s-reads cur-writes))
                       (not (any-common? (stmt-reads-group cur-group) s-writes)))
                  ;; Independent: add to current group
                  (loop (cdr rest) (cons s cur-group)
                        (append s-writes cur-writes) acc)
                  ;; Dependent: start new group
                  (loop (cdr rest) (list s) s-writes
                        (cons (reverse cur-group) acc))))))))

;; Extract written variable names from a CHP statement
(define (stmt-writes s)
  (if (not (pair? s)) '()
      (case (car s)
        ((recv) (list (if (id? (recv-var s))
                         (symbol->string (id-name (recv-var s))) "?")))
        ((assign) (list (if (id? (assign-lhs s))
                            (symbol->string (id-name (assign-lhs s))) "?")))
        ((var-decl var-decl-init var1) (list (cadr s)))
        (else '()))))

;; Extract read variable names from a CHP statement
(define (stmt-reads s)
  (if (not (pair? s)) '()
      (case (car s)
        ((send) (expr-reads (send-val s)))
        ((assign) (expr-reads (assign-rhs s)))
        (else '()))))

;; Read variables from a group of statements
(define (stmt-reads-group group)
  (apply append (map stmt-reads group)))

;; Extract variable references from an expression
(define (expr-reads expr)
  (cond
    ((not (pair? expr)) '())
    ((id? expr)
     (list (symbol->string (id-name expr))))
    (else (apply append (map expr-reads (cdr expr))))))

;; Translate a group of independent statements as a fork/join
;; Returns (entry-place exit-place)
(define (chp-translate-fork! mg stmts)
  (let* ((p-fork (mg-add-place! mg (mg-fresh-id "p")))
         (t-fork (mg-add-transition! mg (mg-fresh-id "t") "fork"))
         (t-join (mg-add-transition! mg (mg-fresh-id "t") "join"))
         (p-join (mg-add-place! mg (mg-fresh-id "p"))))
    (mg-add-arc! mg p-fork t-fork)
    ;; Translate each statement, connect fork→stmt→join
    (for-each
     (lambda (s)
       (let* ((result (chp-translate! mg s))
              (s-entry (car result))
              (s-exit  (cadr result))
              ;; Place from fork to this branch
              (p-branch-in (mg-add-place! mg (mg-fresh-id "p")))
              ;; Place from this branch to join
              (p-branch-out (mg-add-place! mg (mg-fresh-id "p"))))
         (mg-add-arc! mg t-fork p-branch-in)
         (mg-merge-places! mg p-branch-in s-entry)
         (mg-merge-places! mg s-exit p-branch-out)
         (mg-add-arc! mg p-branch-out t-join)))
     stmts)
    (mg-add-arc! mg t-join p-join)
    (list p-fork p-join)))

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
;; 7. ASAP Scheduler
;; ===================================================================
;;
;; Assign each transition to the earliest clock cycle consistent with
;; its data dependencies.  Back-edge arcs (those whose source place
;; has an initial token) are NOT treated as dependencies — they
;; represent the loop iteration boundary.
;;
;; Returns: list of (cycle-number . (transition-id ...)) pairs,
;; sorted by cycle number.

(define (mg-schedule-asap mg)
  ;; Identify back-edge places (those with initial tokens > 0)
  (let* ((back-places (filter (lambda (e) (> (cdr e) 0)) (mg-marking mg)))
         (back-place-ids (map car back-places))
         ;; Build the forward-only dependency: for each transition,
         ;; what transitions must precede it?
         ;; t2 depends on t1 if there exists a place p such that:
         ;;   arc(t1, p) and arc(p, t2) and p is NOT a back-edge place
         (tids (map car (mg-transitions mg)))
         ;; Compute predecessors for each transition
         (pred-map
          (map (lambda (tid)
                 (cons tid
                   (let ((in-places (mg-pre mg tid)))
                     (filter
                      (lambda (src-tid) src-tid)
                      (map (lambda (pid)
                             (if (member pid back-place-ids) #f
                                 (mg-place-src mg pid)))
                           in-places)))))
               tids))
         ;; ASAP: assign each transition to max(pred cycles) + 1
         ;; Process in topological order
         (cycle-map '())  ;; alist of (tid . cycle)
         )
    ;; Iterative relaxation: keep assigning until stable
    (let relax ((changed #t) (iters 0))
      (if (or (not changed) (> iters (length tids)))
          ;; Done — group by cycle
          (let ((groups '()))
            (for-each
             (lambda (entry)
               (let* ((tid (car entry))
                      (cyc (cdr entry))
                      (existing (assoc cyc groups)))
                 (if existing
                     (set-cdr! existing (cons tid (cdr existing)))
                     (set! groups (cons (cons cyc (list tid)) groups)))))
             cycle-map)
            ;; Sort by cycle number
            (sort-by-car groups))
          ;; Relaxation step
          (begin
            (set! changed #f)
            (for-each
             (lambda (tid)
               (let* ((preds (cdr (assoc tid pred-map)))
                      (pred-cycles
                       (map (lambda (ptid)
                              (let ((e (assoc ptid cycle-map)))
                                (if e (cdr e) 0)))
                            preds))
                      (new-cycle (if (null? pred-cycles) 0
                                     (+ 1 (apply max pred-cycles))))
                      (old (assoc tid cycle-map)))
                 (if old
                     (if (> new-cycle (cdr old))
                         (begin (set-cdr! old new-cycle)
                                (set! changed #t)))
                     (begin
                       (set! cycle-map (cons (cons tid new-cycle) cycle-map))
                       (set! changed #t)))))
             tids)
            (relax changed (+ iters 1)))))))

;; Sort an alist by car (numeric)
(define (sort-by-car lst)
  (if (or (null? lst) (null? (cdr lst))) lst
      (let* ((pivot (caar lst))
             (lo (filter (lambda (e) (< (car e) pivot)) (cdr lst)))
             (eq (filter (lambda (e) (= (car e) pivot)) lst))
             (hi (filter (lambda (e) (> (car e) pivot)) (cdr lst))))
        (append (sort-by-car lo) eq (sort-by-car hi)))))

;; Compute the cycle count (number of cycles per loop iteration)
(define (mg-schedule-cycle-count schedule)
  (if (null? schedule) 0
      (+ 1 (caar (reverse schedule)))))

;; Compact schedule: merge consecutive single-transition cycles
;; when the transitions are on different channels (independent).
;; Two transitions are independent if they share no places.
(define (mg-schedule-compact schedule mg)
  (if (or (null? schedule) (null? (cdr schedule)))
      schedule
      (let loop ((groups schedule) (acc '()))
        (if (null? groups) (renumber-schedule (reverse acc))
            (if (null? (cdr groups))
                (loop '() (cons (car groups) acc))
                ;; Try to merge current group with next
                (let* ((g1 (car groups))
                       (g2 (cadr groups))
                       (t1s (cdr g1))
                       (t2s (cdr g2)))
                  (if (mg-transitions-independent? mg t1s t2s)
                      ;; Merge: combine into one group
                      (loop (cons (cons (car g1) (append t1s t2s))
                                  (cddr groups))
                            acc)
                      ;; Don't merge: keep g1, continue
                      (loop (cdr groups) (cons g1 acc)))))))))

;; Check if two sets of transitions share no intermediate places
(define (mg-transitions-independent? mg tids1 tids2)
  (let ((out1 (apply append (map (lambda (t) (mg-post mg t)) tids1)))
        (in2  (apply append (map (lambda (t) (mg-pre mg t)) tids2))))
    ;; Independent if no output place of tids1 is an input of tids2
    (not (any-common? out1 in2))))

(define (any-common? lst1 lst2)
  (let loop ((l lst1))
    (if (null? l) #f
        (if (member (car l) lst2) #t
            (loop (cdr l))))))

;; Renumber cycles 0, 1, 2, ... after compaction
(define (renumber-schedule groups)
  (let loop ((gs groups) (n 0) (acc '()))
    (if (null? gs) (reverse acc)
        (loop (cdr gs) (+ n 1)
              (cons (cons n (cdr (car gs))) acc)))))

;; ===================================================================
;; 8. Schedule → Enable Equations
;; ===================================================================
;;
;; For each cycle group, compute the enable condition:
;; A transition is enabled when all its non-back-edge input places
;; have tokens.  In RTL terms, this means all upstream valid signals
;; are asserted and all downstream ready signals are asserted.

(define (mg-schedule->enables schedule mg)
  (map (lambda (group)
         (let* ((cycle (car group))
                (tids (cdr group))
                ;; Collect all input places (non-back-edge) for this group
                (back-places (filter (lambda (e) (> (cdr e) 0)) (mg-marking mg)))
                (back-ids (map car back-places))
                (input-places
                 (apply append
                   (map (lambda (tid)
                          (filter (lambda (pid) (not (member pid back-ids)))
                                  (mg-pre mg tid)))
                        tids)))
                ;; Map places to their source transitions' labels
                (enable-terms
                 (map (lambda (pid)
                        (let ((src (mg-place-src mg pid)))
                          (if src
                              (let ((label (assoc src (mg-transitions mg))))
                                (if label (cdr label) pid))
                              pid)))
                      input-places)))
           (cons cycle enable-terms)))
       schedule))

;; ===================================================================
;; 9. Schedule → FSM States (for synth-rtl.scm integration)
;; ===================================================================
;;
;; Convert a scheduled marked graph into a list of FSM state records
;; compatible with synth-rtl.scm's (state name actions comm next).
;;
;; Each cycle becomes one FSM state.  Transitions in the same cycle
;; fire concurrently.  The enable equation determines when the state
;; advances.

(define (mg-schedule->fsm-states schedule mg loop-target)
  (let ((n-cycles (length schedule)))
    (let loop ((groups schedule) (idx 0) (acc '()))
      (if (null? groups)
          (reverse acc)
          (let* ((group (car groups))
                 (cycle (car group))
                 (tids (cdr group))
                 (state-name (string-append "S" (number->string idx)))
                 (next-name (if (null? (cdr groups))
                                (or loop-target "S0")
                                (string-append "S" (number->string (+ idx 1)))))
                 ;; Classify transitions: recv, send, or assign
                 (recvs (filter (lambda (tid)
                           (let ((l (cdr (assoc tid (mg-transitions mg)))))
                             (and (> (string-length l) 5)
                                  (string=? (substring l 0 5) "recv:"))))
                         tids))
                 (sends (filter (lambda (tid)
                           (let ((l (cdr (assoc tid (mg-transitions mg)))))
                             (and (> (string-length l) 5)
                                  (string=? (substring l 0 5) "send:"))))
                         tids))
                 (assigns (filter (lambda (tid)
                            (let ((l (cdr (assoc tid (mg-transitions mg)))))
                              (and (> (string-length l) 7)
                                   (string=? (substring l 0 7) "assign:"))))
                          tids))
                 ;; Build the state record
                 ;; For now: if there are recv/send transitions, they define
                 ;; the communication; assigns are actions
                 (actions (map (lambda (tid)
                                (let ((label (cdr (assoc tid (mg-transitions mg)))))
                                  (list 'mg-action label)))
                              assigns))
                 ;; Communication: first recv or send (simplified)
                 (comm (cond
                        ((pair? recvs)
                         (let ((label (cdr (assoc (car recvs) (mg-transitions mg)))))
                           (list 'mg-recv label)))
                        ((pair? sends)
                         (let ((label (cdr (assoc (car sends) (mg-transitions mg)))))
                           (list 'mg-send label)))
                        (else #f))))
            (loop (cdr groups) (+ idx 1)
                  (cons (list 'mg-state state-name tids comm next-name actions)
                        acc)))))))

;; ===================================================================
;; 10. Delay annotations
;; ===================================================================
;;
;; Each transition has a combinational delay (in arbitrary units).
;; Default delay is 1.  The retimer uses these to determine which
;; transitions can share a clock cycle.

(define *mg-delays* '())  ;; alist of (transition-id . delay)

(define (mg-set-delay! mg tid delay)
  (let ((entry (assoc tid *mg-delays*)))
    (if entry (set-cdr! entry delay)
        (set! *mg-delays* (cons (cons tid delay) *mg-delays*)))))

(define (mg-get-delay mg tid)
  (let ((entry (assoc tid *mg-delays*)))
    (if entry (cdr entry) 1)))  ;; default delay = 1

(define (mg-reset-delays!)
  (set! *mg-delays* '()))

;; ===================================================================
;; 11. Retiming (Leiserson-Saxe)
;; ===================================================================
;;
;; Given a target clock period T, find a retiming that minimizes the
;; number of cycles per iteration.  Two transitions can share a cycle
;; if the place between them has 0 tokens (after retiming) and their
;; combined delay <= T.
;;
;; Simplified algorithm for marked graphs (no choice):
;; 1. Build the constraint graph: for each place p from u to v,
;;    the retiming must satisfy w(p) + r(v) - r(u) >= 0.
;; 2. For each pair (u,v) that we want in the same cycle:
;;    w(p) + r(v) - r(u) = 0 and d(u) + d(v) <= T.
;; 3. Solve greedily: merge transitions into cycles front-to-back
;;    while the combined delay fits.
;;
;; We use a simpler greedy approach rather than full Bellman-Ford:
;; walk transitions in schedule order, merge consecutive transitions
;; into the same cycle when their combined delay fits the target.

(define (mg-retime mg target-clock)
  ;; Get the ASAP schedule (linear order of transitions)
  (let* ((schedule (mg-schedule-asap mg))
         ;; Flatten to ordered list of transition IDs
         (all-tids (apply append (map cdr schedule)))
         ;; Identify back-edge places
         (back-places (filter (lambda (e) (> (cdr e) 0)) (mg-marking mg)))
         (back-ids (map car back-places)))
    ;; Greedy merging: walk transitions, accumulate delay,
    ;; start a new cycle when the target would be exceeded
    (let loop ((tids all-tids)
               (cur-cycle 0)
               (cur-delay 0)
               (cur-group '())
               (result '()))
      (if (null? tids)
          ;; Emit final group
          (let ((final (if (null? cur-group) result
                          (cons (cons cur-cycle (reverse cur-group)) result))))
            (sort-by-car (reverse final)))
          (let* ((tid (car tids))
                 (d (mg-get-delay mg tid))
                 (new-delay (+ cur-delay d))
                 ;; Check if this transition is connected to prev by a
                 ;; non-back-edge place (i.e., they're in sequence)
                 (can-merge
                  (and (<= new-delay target-clock)
                       ;; Must be forward-connected (not independent)
                       ;; For now: always try to merge if delay fits
                       #t)))
            (if can-merge
                ;; Merge into current cycle
                (loop (cdr tids) cur-cycle new-delay
                      (cons tid cur-group) result)
                ;; Start new cycle
                (loop (cdr tids) (+ cur-cycle 1) d
                      (list tid)
                      (if (null? cur-group) result
                          (cons (cons cur-cycle (reverse cur-group)) result)))))))))

;; Apply retiming to produce a new schedule.
;; Returns a schedule (list of (cycle . transitions) pairs).
(define (mg-schedule-and-retime mg target-clock)
  (mg-retime mg target-clock))

;; Compute the retimed token assignment.
;; For transitions merged into the same cycle, the places between
;; them effectively have 0 tokens (the data passes through
;; combinationally within the cycle).
(define (mg-retimed-tokens mg retimed-schedule)
  (let* ((tids-by-cycle
          (map (lambda (g) (cons (car g) (cdr g))) retimed-schedule))
         ;; Build a map from tid -> cycle
         (tid-cycle '()))
    (for-each
     (lambda (g)
       (for-each
        (lambda (tid) (set! tid-cycle (cons (cons tid (car g)) tid-cycle)))
        (cdr g)))
     retimed-schedule)
    ;; For each place, compute new token count
    ;; If src and dst are in the same cycle: tokens = 0 (merged)
    ;; If dst cycle > src cycle: tokens = original
    ;; Back-edge places keep their tokens
    (let ((back-places (filter (lambda (e) (> (cdr e) 0)) (mg-marking mg)))
          (back-ids (map car back-places)))
      (map (lambda (p-entry)
             (let* ((pid (car p-entry))
                    (orig-tokens (cdr p-entry)))
               (if (member pid back-ids)
                   (cons pid orig-tokens)  ;; back-edge: keep
                   (let ((src (mg-place-src mg pid))
                         (dst (mg-place-dst mg pid)))
                     (if (and src dst)
                         (let ((src-cyc (let ((e (assoc src tid-cycle)))
                                         (if e (cdr e) 0)))
                               (dst-cyc (let ((e (assoc dst tid-cycle)))
                                          (if e (cdr e) 0))))
                           (if (= src-cyc dst-cyc)
                               (cons pid 0)     ;; same cycle: merged
                               (cons pid 1)))   ;; different cycles: register
                         (cons pid orig-tokens))))))
           (mg-marking mg)))))

;; ===================================================================
;; 12. Pragma handling
;; ===================================================================
;;
;; Pragmas from the CHP body modify the marked-graph schedule:
;;   (pragma "schedule_together" ((ident "L") (ident "M")))
;;   (pragma "insert_skid" ((ident "ch")))
;;   (pragma "max_cycles" ((int-lit 2)))
;;   (pragma "serialize" ((ident "A") (ident "B")))

;; Extract all pragmas from a CHP statement list.
;; Returns: list of (pragma-name . args) pairs.
(define (mg-extract-pragmas stmts)
  (let loop ((ss stmts) (acc '()))
    (if (null? ss) (reverse acc)
        (let ((s (car ss)))
          (cond
           ((not (pair? s)) (loop (cdr ss) acc))
           ((eq? (car s) 'pragma)
            (let ((name (cadr s))
                  (args (caddr s)))
              (loop (cdr ss) (cons (cons name args) acc))))
           ((memq (car s) '(seq chp-block loop))
            (loop (append (cdr s) (cdr ss)) acc))
           (else (loop (cdr ss) acc)))))))

;; Extract a name from a pragma argument: (id X) → "X", bare number → N
(define (pragma-arg-value arg)
  (cond ((id? arg)
         (symbol->string (id-name arg)))
        ((and (pair? arg) (memq (car arg) '(int-lit hex-lit))) (cadr arg))
        ((string? arg) arg)
        ((number? arg) arg)
        (else #f)))

;; Find transitions whose labels contain a port/variable name.
(define (mg-find-transitions-by-port mg port-name)
  (filter (lambda (t)
            (let ((label (cdr t)))
              (and (string? label)
                   (or (string-contains? label (string-append ":" port-name))
                       (string-contains? label (string-append "->" port-name))))))
          (mg-transitions mg)))

;; Simple string-contains? for mscheme
(define (string-contains? s sub)
  (let ((slen (string-length s))
        (sublen (string-length sub)))
    (let loop ((i 0))
      (if (> (+ i sublen) slen) #f
          (if (string=? (substring s i (+ i sublen)) sub) #t
              (loop (+ i 1)))))))

;; Apply schedule_together: merge cycle groups containing named transitions.
(define (mg-apply-schedule-together schedule mg names target-clock)
  ;; Find transition IDs that match the named ports
  (let* ((match-tids
          (apply append
            (map (lambda (name)
                   (map car (mg-find-transitions-by-port mg name)))
                 names)))
         ;; Find the cycle numbers containing these transitions
         (match-cycles
          (filter (lambda (c) c)
            (map (lambda (tid)
                   (let loop ((groups schedule))
                     (if (null? groups) #f
                         (if (member tid (cdr (car groups)))
                             (car (car groups))
                             (loop (cdr groups))))))
                 match-tids)))
         (unique-cycles (unique-numbers match-cycles)))
    (if (<= (length unique-cycles) 1)
        schedule  ;; already in same cycle
        ;; Merge all matching cycles into the earliest one
        (let* ((target-cycle (apply min unique-cycles))
               (merged-tids
                (apply append
                  (map (lambda (g)
                         (if (member (car g) unique-cycles)
                             (cdr g) '()))
                       schedule)))
               ;; Check combined delay
               (total-delay
                (apply + (map (lambda (tid) (mg-get-delay mg tid))
                              merged-tids))))
          (if (and target-clock (> total-delay target-clock))
              (begin
                (display (string-append
                 "WARNING: schedule_together would exceed clock period ("
                 (number->string total-delay) " > "
                 (number->string target-clock) ")"))
                (newline)
                schedule)
              ;; Rebuild schedule with merged group
              (renumber-schedule
               (sort-by-car
                (cons (cons target-cycle merged-tids)
                      (filter (lambda (g)
                                (not (member (car g) unique-cycles)))
                              schedule)))))))))

(define (unique-numbers lst)
  (let loop ((r lst) (acc '()))
    (if (null? r) (reverse acc)
        (if (member (car r) acc) (loop (cdr r) acc)
            (loop (cdr r) (cons (car r) acc))))))

;; Apply insert_skid: add an extra place with a token on a channel.
(define (mg-apply-insert-skid mg channel-name)
  (let ((matching (mg-find-transitions-by-port mg channel-name)))
    (if (null? matching)
        (begin (display (string-append "WARNING: insert_skid: no transition for "
                                       channel-name)) (newline))
        ;; Find the place after the first matching transition
        (let* ((tid (car (car matching)))
               (out-places (mg-post mg tid)))
          (if (pair? out-places)
              (let* ((p-orig (car out-places))
                     (p-skid (mg-add-place! mg (mg-fresh-id "p_skid")))
                     (t-skid (mg-add-transition! mg (mg-fresh-id "t_skid")
                               (string-append "skid:" channel-name))))
                ;; Insert: tid → p-skid → t-skid → p-orig (existing)
                ;; Redirect the arc from tid to p-orig to go to p-skid
                (mg-set-arcs! mg
                  (map (lambda (a)
                         (if (and (string=? (car a) tid)
                                  (string=? (cdr a) p-orig))
                             (cons tid p-skid)
                             a))
                       (mg-arcs mg)))
                (mg-add-arc! mg p-skid t-skid)
                (mg-add-arc! mg t-skid p-orig)
                ;; Add a token to the skid place (the slack)
                (mg-set-tokens! mg p-skid 1)
                (mg-set-delay! mg t-skid 0)))))))

;; Apply max_cycles: check that schedule doesn't exceed N cycles.
(define (mg-apply-max-cycles schedule n)
  (let ((actual (length schedule)))
    (if (> actual n)
        (begin
          (display (string-append
           "ERROR: schedule has " (number->string actual)
           " cycles but pragma max_cycles(" (number->string n)
           ") requires at most " (number->string n) "."))
          (newline)
          #f)
        #t)))

;; Apply serialize: add a dependency arc from t1 to t2.
(define (mg-apply-serialize mg name1 name2)
  (let ((t1s (mg-find-transitions-by-port mg name1))
        (t2s (mg-find-transitions-by-port mg name2)))
    (if (or (null? t1s) (null? t2s))
        (begin (display (string-append "WARNING: serialize: can't find transitions for "
                                       name1 " or " name2)) (newline))
        (let* ((t1 (car (car t1s)))
               (t2 (car (car t2s)))
               ;; Add a place from t1 to t2 with 0 initial tokens
               (p-dep (mg-add-place! mg (mg-fresh-id "p_dep"))))
          (mg-add-arc! mg t1 p-dep)
          (mg-add-arc! mg p-dep t2)
          (mg-set-tokens! mg p-dep 0)))))

;; Apply all pragmas to a schedule and marked graph.
;; Returns the (possibly modified) schedule.
(define (mg-apply-pragmas pragmas schedule mg target-clock)
  (let loop ((ps pragmas) (sched schedule))
    (if (null? ps) sched
        (let* ((p (car ps))
               (name (car p))
               (args (cdr p))
               (arg-vals (map pragma-arg-value args)))
          (cond
           ((string=? name "schedule_together")
            (loop (cdr ps)
                  (mg-apply-schedule-together sched mg arg-vals target-clock)))
           ((string=? name "insert_skid")
            (mg-apply-insert-skid mg (car arg-vals))
            ;; Re-schedule after structural change
            (loop (cdr ps)
                  (if target-clock
                      (mg-retime mg target-clock)
                      (mg-schedule-asap mg))))
           ((string=? name "max_cycles")
            (mg-apply-max-cycles sched (car arg-vals))
            (loop (cdr ps) sched))
           ((string=? name "serialize")
            (if (>= (length arg-vals) 2)
                (begin
                  (mg-apply-serialize mg (car arg-vals) (cadr arg-vals))
                  ;; Re-schedule after structural change
                  (loop (cdr ps)
                        (if target-clock
                            (mg-retime mg target-clock)
                            (mg-schedule-asap mg))))
                (loop (cdr ps) sched)))
           ((string=? name "clock_domain")
            ;; clock_domain(ProcessName, clk_id)
            ;; Record the mapping; cross-domain channels get CDC latency
            (if (>= (length arg-vals) 2)
                (let ((proc-name (car arg-vals))
                      (clk-id (cadr arg-vals)))
                  (set! *mg-clock-domains*
                        (cons (cons proc-name clk-id) *mg-clock-domains*))
                  (display (string-append "  clock_domain: " proc-name
                           " → clk" (if (number? clk-id)
                                        (number->string clk-id)
                                        (if (string? clk-id) clk-id "?"))
                           (string #\newline)))))
            (loop (cdr ps) sched))
           (else
            ;; Unknown pragma: skip
            (loop (cdr ps) sched)))))))

;; Clock domain map: alist of (process-name . clock-id)
(define *mg-clock-domains* '())

;; Check if two processes are in different clock domains
(define (mg-cross-domain? proc1 proc2)
  (let ((d1 (assoc proc1 *mg-clock-domains*))
        (d2 (assoc proc2 *mg-clock-domains*)))
    (and d1 d2 (not (equal? (cdr d1) (cdr d2))))))

;; Mark a place as non-retimable (CDC boundary)
;; CDC places have fixed latency (3 cycles) and cannot be retimed
(define *mg-cdc-places* '())

(define (mg-mark-cdc-place! place-id latency)
  (set! *mg-cdc-places* (cons (cons place-id latency) *mg-cdc-places*)))

(define (mg-is-cdc-place? place-id)
  (assoc place-id *mg-cdc-places*))

;; ===================================================================
;; 14. Display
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
