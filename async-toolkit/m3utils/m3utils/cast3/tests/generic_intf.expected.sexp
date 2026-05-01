(cast3-file
  (interface "WordData"
    (type-def "T" (integer #f #f 32 ())))
  (generic-interface "FIFO" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (member-access (id Elem) T))
        (port "Deq" + (member-access (id Elem) T)))))
  (module "FIFO" (exports "FIFO")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "buf" (array-type (subrange-type 0 (- (id Depth) 1)) (member-access (id Elem) T))) (var-decl "head" (integer #f #f () (0 (- (id Depth) 1)))) (var-decl "tail" (integer #f #f () (0 (- (id Depth) 1)))) (var-decl "count" (integer #f #f () (0 (id Depth)))) (sequence (assign (id head) 0) (assign (id tail) 0) (assign (id count) 0) (do
          (nondet-if
                (guard (< (id count) (id Depth))
                  (sequence (recv (id Enq) (array-access (id buf) (id tail))) (assign (id tail) (% (+ (id tail) 1) (id Depth))) (assign (id count) (+ (id count) 1))))
                (guard (> (id count) 0)
                  (sequence (send (id Deq) (array-access (id buf) (id head))) (assign (id head) (% (+ (id head) 1) (id Depth))) (assign (id count) (- (id count) 1)))))))))))))
  (interface-inst "WordFIFO" (instantiated-type (id FIFO) (actuals (id WordData)))
))
