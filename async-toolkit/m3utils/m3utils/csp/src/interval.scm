; Copyright (c) 2025 Intel Corporation.  All rights reserved.  See the file COPYRIGHT for more information.
; SPDX-License-Identifier: Apache-2.0

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; interval.scm -- interval arithmetic on CSP programs
;;
;; Most of the interval arithmetic is straightforward, even if some
;; of it is a bit messy.
;;
;; Interval arithmetic on bitwise operators is not entirely
;; straightforward, and some of the intervals used here may not be
;; tight.  It is however believed they are all sound as coded.
;;
;; If in doubt, 

(define (interval-dbg . x)
  (apply dis x)
  )

(define (make-binop op lst)
  ;; given a list of expressions, make binary op across them
  (cond ((null? lst) (error "make-binop of empty list"))
        ((not (list? lst)) (error "make-binop : not a list : " lst))
        ((= 1 (length lst)) (car lst))
        ((= 2 (length lst)) `(,op ,(car lst) ,(cadr lst)))
        (else `(,op ,(car lst) ,(make-binop op (cdr lst)))))
  )

(define er-expr #f)
(define er-syms #f)

(define (bit-range b)
  ;; the range of a word of b bits
  ;; not sure what a negative number of bits means
  (range-intersection
   (range-extend (range-- (range-<< *range1* b) *range1*) *big0*)
   *range-nonneg*
   )
  )


(define (expr-range expr syms)
  ;; should remove globals here...
  (interval-dbg "expr-range : expr : " (stringify expr) dnl)
  (set! er-expr expr)
  (set! er-syms syms)
  
  (cond ((bigint? expr) (make-point-range expr))

        ;; Scheme #t/#f boolean literals: fold-constants and && / ||
        ;; evaluate constant-expression guards and produce bare #t/#f.
        ;; Both modes must handle them (equal_46_C has `x = (&& 2 1)`
        ;; which folds to #t before range analysis).
        ;;
        ;; FCSP: true = -1, false = 0   (csp.tex §Boolean, line 716)
        ;; CHP-3: true = 1, false = 0   (cast3c adapter convention)
        ;;
        ;; Per MODE ISOLATION PRINCIPLE (cast3/AGENTS.md): same entry
        ;; point, different integer mapping per language mode.
        ((eq? expr #t)
         (make-point-range (if (chp3-mode?) *big1* (- *big1*))))
        ((eq? expr #f) (make-point-range *big0*))

        ((not (pair? expr))
         (error "expr-range : not an integer expression : " expr))

        ((ident? expr)
         (let* ((id  (cadr expr))
                (rng (search-range *the-rng-tbl* id))
                (dcl (search-range *the-dcl-tbl* id))
                (glb (search-range *the-global-ranges* id))
                (res (range-intersection rng dcl glb))
               )
           res)
         )

        ((call-intrinsic? expr)

         (cond
          ((eq? 'pack (cadr expr))
           (let* ((struct (caddr expr))
                  (id     (cadr struct))
                  (ty     (retrieve-defn id syms))
                  (sdecl  (lookup-struct-decl (caddr ty)))
                  )
             
             (dis "call-intrinsic pack : sdecl : " sdecl dnl)
             
             (make-uint-range (structdecl-width sdecl))
             ))

          ((eq? 'random (cadr expr))
           (let* ((argrange (expr-range (caddr expr) syms)))
             (bit-range argrange))
           )
          
          (else *range-complete*)
          );;dnoc
         )

        ((binary-expr? expr)
         (let* ((op (car expr))
                (rop (eval (symbol-append 'range- op))))
           (rop (expr-range (cadr expr) syms)
                (expr-range (caddr expr) syms)))
         )

        ((unary-expr? expr)
         (let* ((op (car expr))
                (rop (eval (symbol-append 'range- op))))
           (rop (expr-range (cadr expr) syms)))
         )

        ((bits? expr)
         (let* ((bexpr          (get-bits-expr expr))
                (bmin           (expr-range (get-bits-min expr) syms))
                (bmax           (expr-range (get-bits-max expr) syms))

                (source-range   (expr-range bexpr syms)) ;; range of source

                (extract-mask-range ;; range of extraction
                 (bit-range bmax))
                )

           (range-& source-range extract-mask-range)))

        ((array-access? expr)
         (expr-range (cadr expr) syms))
        
        (else *range-complete*))
  )
(define (assignment-range ass port-tbl)
  ;; compute the range of an assignment
  ;; the "ass" should be in the format of the ass-tbl,
  ;; that is: (ass syms id vals)
  ;;
  ;; Guard: malformed entries (e.g., from skip in else branches
  ;; or proc-call VAR args with incomplete data) can have fewer
  ;; than 4 elements.  Return complete range for those.
  (if (< (length ass) 4)
      *range-complete*
      (assignment-range-impl ass port-tbl)))

(define (assignment-range-impl ass port-tbl)

  (set! *ar-ass* ass)

  (define syms (cadr   ass))
  (define id   (caddr  ass))
  (define vals (cadddr ass))

  (interval-dbg "assignment-range syms " syms dnl)
  (interval-dbg "assignment-range id   " id   dnl)
  (interval-dbg "assignment-range vals " vals dnl)

  (define (channel-value-range channel-designator)
    (let* ((id        (get-designator-id channel-designator))
           (chan-decl (port-tbl 'retrieve id)))
      ;; Guard: if the channel is not in the port table, return
      ;; complete range rather than crashing on short/missing entries.
      (if (or (not (pair? chan-decl))
              (< (length chan-decl) 4))
          *range-complete*
      (let ((chan-type (cadddr chan-decl)))

      (interval-dbg "cvr : id : " id dnl)
      (interval-dbg "cvr : cd : " chan-decl dnl)

      ;; CAST3-GENERIC: derive range from the declared cspc type
      (if (and (pair? chan-type) (eq? (car chan-type) 'channel)
               (eq? (cadr chan-type) 'CAST3-GENERIC))
          (let ((cspc-type (caddr chan-type)))
            (cond ((and (pair? cspc-type) (eq? (car cspc-type) 'integer))
                   (let ((signed (caddr cspc-type))
                         (w (cadddr cspc-type))
                         (bounds (car (cddddr cspc-type))))
                     ;; Use explicit bounds if available, else derive from type
                     (if (and (pair? bounds) (= (length bounds) 2))
                         (make-range (car bounds) (cadr bounds))
                         (if (eq? signed #t)
                             (make-sint-range w)
                             (make-uint-range w)))))
                  ((and (pair? cspc-type) (eq? (car cspc-type) 'boolean))
                   (make-uint-range 1))
                  (else *maximum-uint-range*)))
          ;; FCSP: width-based range
          (make-uint-range (get-channel-type-bit-width chan-type)))
      )))
    )

  (define (loop-range loop-stmt)
    (let* ((the-range (get-loop-range loop-stmt))
           (min-expr  (cadr the-range))
           (max-expr  (caddr the-range)))
      (interval-dbg "loop-range " loop-stmt dnl)
      (make-range (range-min (expr-range min-expr syms))
                  (range-max (expr-range max-expr syms)))))
      
  (define (get-bits-interval bs)

    (interval-dbg "get-bits-interval : bs : " bs dnl)
    (let* ((the-index-range (range-union (expr-range (get-bits-min bs) syms)
                                         (expr-range (get-bits-max bs) syms)))
           (the-range
            (range-extend  ;; this is a little bit pessimistic
             (range-- (range-<< *range1* the-index-range) *range1*)
             *big0*)))

      (interval-dbg "get-bits-interval : the-index-range : " the-index-range dnl)
      (interval-dbg "get-bits-interval : the-range       : " the-range dnl)

      the-range
;;      *range-complete*
      )
    )
  
  (let* ((ass-stmt   (car ass))
         (is-recv    (recv?   ass-stmt))
         (is-assn    (assign? ass-stmt))
         (is-loop    (loop?   ass-stmt))
         (is-bits-lhs(and is-assn (bits? (get-assign-lhs ass-stmt))))
         (simple-rhs (and is-assn (ident? (get-assign-rhs ass-stmt)))))

    (interval-dbg "assignment-range ass-stmt   " ass-stmt dnl)
    (interval-dbg "assignment-range is-recv    " is-recv dnl)
    (interval-dbg "assignment-range is-assn    " is-assn dnl)
    (interval-dbg "assignment-range is-loop    " is-loop dnl)
    (interval-dbg "assignment-range simple-rhs " simple-rhs dnl)
    
    (cond (is-recv
           (channel-value-range (get-recv-lhs ass-stmt)))

          (is-bits-lhs ;; we do this for now...
           (get-bits-interval (get-assign-lhs ass-stmt)))

;;          (simple-rhs
;;           (declared-ident-range (cadr (get-assign-rhs ass-stmt)) syms))

          (is-assn ;; an expression
           (expr-range (get-assign-rhs ass-stmt) syms))

          (is-loop
           (loop-range ass-stmt)
           )

          ;; CHP-3: proc-call VAR arg — variable may take any value.
          ((and (pair? ass-stmt) (eq? (car ass-stmt) 'eval))
           *range-complete*)

          (else
           (error "dont understand assignment " (stringify ass)))))
  )

(define (var-ass-range id ass-tbl port-tbl)

  ;; I think we have a bug here.
  ;; if we have a bits() on the LHS, this won't be right, I don't think.

  (let* ((var-asses   (ass-tbl 'retrieve id))
         (var-ranges  (if (eq? var-asses '*hash-table-search-failed*)
                         '()  ;; declared but never assigned
                         (map (lambda(ass)(assignment-range ass port-tbl))
                              var-asses))))
    (interval-dbg "var-ass-range : var-asses  : " var-asses dnl)
    (interval-dbg "var-ass-range : var-ranges : " var-ranges dnl)
    var-ranges
    )
  )

(define (get-fundamental-type-range decl)
  (if (and (pair?  decl) (eq? 'array (car decl)))
      (get-fundamental-type-range (caddr decl))
      (get-type-range decl)))

(define (declared-ident-range id syms)
  (let ((decl (retrieve-defn id syms)))
    (get-fundamental-type-range decl))
  )

(define (search-range tbl id)
  (let ((tentative (tbl 'retrieve id)))
    (if (eq? tentative '*hash-table-search-failed*)
        *range-complete*
        tentative
        )
    )
  )

(define (get-loop-range-range stmt syms)
  ;; I think maybe we don't need this...
  (let* ((lr      (get-loop-range stmt))
         (lrminx  (cadr lr))
         (lrmaxx  (caddr lr))
         
         (lrminxr (expr-range lrminx syms))
         (lrmaxxr (expr-range lrmaxx syms))
         (res     (range-union lrminxr lrmaxxr))
        )

    (dis "get-loop-range-range stmt     : " stmt dnl)
    (dis "get-loop-range-range lr       : " lr dnl)

    (dis "get-loop-range-range lrminx   : " lrminx dnl)
    (dis "get-loop-range-range lrmaxx   : " lrmaxx dnl)

    (dis "get-loop-range-range lrminxr  : " lrminxr dnl)
    (dis "get-loop-range-range lrmaxxr  : " lrmaxxr dnl)

    (dis "get-loop-range-range res      : " res dnl)

    res
    )
  )

(define (seed-integer-ranges!)
  (map (lambda(id)(*the-rng-tbl* 'add-entry! id (*the-dcl-tbl* 'retrieve id)))
       (*the-dcl-tbl* 'keys))
  )

(define (get-id-range id)
  ;; based on the tables, what is the range for id?
  ;; if there is more than one assignment, we just have to return
  ;; its own declaration?
  (let*( (dcl-range (*the-dcl-tbl* 'retrieve id))
         (id-ranges (var-ass-range id *the-ass-tbl* *the-prt-tbl*))
         (ass-range
          (if (null? id-ranges)
              *range-complete*
              (apply range-union id-ranges)
              );;fi
          )
         )
    (if (eq? dcl-range '*hash-table-search-failed*)
        ass-range
        (range-intersection ass-range dcl-range))
    )
  )

(define (update-id-range! id rng-tbl)
  (dis "update-id-range! " id dnl)
  
  (let*((old-range (rng-tbl 'retrieve id))

        (dcl-range (*the-dcl-tbl* 'retrieve id))

        (id-range  (get-id-range id))
        
        (new-range
         (cond ((eq? dcl-range '*hash-table-search-failed*)
                ;; no declaration, we have to rely on assignments
                id-range)

               ((range-contains? dcl-range id-range)

                ;; this is a bit tricky:
                ;; if the computed range actually overruns the
                ;; identifier range, we don't have a contracting range
                ;; anymore, so therefore we can't just take the intersection
                ;; -- in that case, we go to the else below.
                
                (range-intersection dcl-range id-range))
         
               (else
                dcl-range)
               )
         )
        )
        
    ;; If range computation produces an empty range (e.g., from
    ;; XOR overflow), fall back to declared range instead of erroring.
    ;; If there is no declared range either (loop indices without var1),
    ;; fall back to *range-complete*.
    (if (range-empty? new-range)
        (set! new-range (if (eq? dcl-range '*hash-table-search-failed*)
                            *range-complete*
                            dcl-range)))

    (if (eq? old-range '*hash-table-search-failed*)
        (rng-tbl 'add-entry! id new-range)
        (rng-tbl 'update-entry! id new-range))
    (not (equal? old-range new-range))
    )
  )

(define (update-id-ranges! rng-tbl)
  ;; on each iteration we have to re-evaluate the loop ranges, since
  ;; they can change.  Right?  (They literally *are* ranges.)
  (eval (apply or
               (map (lambda(id)(update-id-range! id rng-tbl))
                    (the-typed-ids))
               )
        )
  )

(define *max-range-iters* 10)

(define (close-integer-ranges!)
  (iterate-until-false
   (lambda()(update-id-ranges! *the-rng-tbl*))
   *max-range-iters*
   )
  (dis "=========  INTEGER RANGES COMPUTED :" dnl)
  (display-the-ranges)
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define (make-sint-range bits)
  ;; what is the integer range of a <bits>-bit sint?
  (xnum-eval
   `(make-range (- (pow 2 (- ,bits 1))  )
                (- (pow 2 (- ,bits 1)) 1) )))

(define (make-uint-range bits)
  ;; what is the integer range of a <bits>-bit uint?
  (xnum-eval
   `(make-range 0 (- (pow 2 ,bits) 1))))

(define gtr-dt #f)

(define (get-type-range declared-type)
  (set! gtr-dt declared-type)
  (cond

   ((array-type? declared-type)
    (get-type-range (peel-array declared-type))
    )
   
   ((integer-type? declared-type)
    (let ((bitsiz (cadddr declared-type))
          (sint   (caddr  declared-type)))
      
      (cond ((null? bitsiz) *range-complete*)
            
            (sint        (make-sint-range bitsiz))
            (else        (make-uint-range bitsiz)))
      
      )
    )

   ;; CHP-3 mode: string and boolean types have no numeric range;
   ;; return complete range to avoid errors during interval analysis.
   ;; FCSP never reaches here because callers guard with integer-type?.
   ((boolean-type? declared-type) (make-point-range (if (chp3-mode?) *big1* (- *big1*))))
   ((string-type? declared-type)  *range-complete*)

   (else
    (error "get-type-range : not an rangeable type : " declared-type))

   )
  )

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;;
;; code for validating the range operations above in this file
;;
;; call as follows:
;;
;; (validate-range-binop '+ 100 (make-range (bn -100) (bn +100))
;;                              (make-range (bn -100) (bn +100)))
;;

(define (validate-range-binop op count rra rrb)
  ;; random testing of the range code

  (define xnum-op (eval (symbol-append 'xnum- op)))

  (define range-op (eval (symbol-append 'range- op)))
  
  (define (validate-specific ra rb rc count)
    ;; when the input ranges are ra, rb, draw some values and check them

    (if (= 0 count)
        'ok
        (begin
          (let* ((a (xnum-random ra))
                 (b (xnum-random rb))
                 (c (xnum-op a b)))
            (if (not (range-member? c rc))
                (begin
                  (set! *fail-op* xnum-op)
                  (set! *fail-ra* ra)
                  (set! *fail-rb* rb)
                  (set! *fail-a*  a)
                  (set! *fail-b*  b)
                  (set! *fail-rc* rc)
                  (set! *fail-c*  c)
                  
                  (error
                   (string-append
                    "not in range : (" xnum-op " " a " " b ") = " c
                    " NOT IN (" range-op " " ra " " rb ") = " rc))
                  )
                )
            )

          (validate-specific ra rb rc (- count 1))
          )
        )
    )

  
  (if (= 0 count)
      'ok
      (begin
        (let* ((ra    (make-random-range rra))
               (rb    (make-random-range rrb))
               (rc    (range-op ra rb))
               )

          (bigint-dbg "validate-specific " ra rb rc count dnl)
          (validate-specific ra rb rc count))
        (validate-range-binop op (- count 1) rra rrb))))




