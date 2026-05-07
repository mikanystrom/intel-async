(cast3-file
  (interface "ByteElem"
    (type-def "T" (integer #f #f 8 (0 255))))
  (interface "NibbleElem"
    (type-def "T" (integer #f #f 4 (0 15))))
  (generic-interface "FIFO2" (params (param-nat "Depth") (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (member-access (id Elem) T))
        (port "Deq" + (member-access (id Elem) T))
        (port "Full" + (boolean #f))
        (port "Empty" + (boolean #f)))))
  (module "FIFO2" (exports "FIFO2")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id buf) (array-type (subrange-type 0 (- (id Depth) 1)) (member-access (id Elem) T)) none)) (var1 (decl1 (id head) (integer #f #f () (0 (- (id Depth) 1))) none)) (var1 (decl1 (id tail) (integer #f #f () (0 (- (id Depth) 1))) none)) (var1 (decl1 (id count) (integer #f #f () (0 (id Depth))) none)) (sequence (assign (id head) 0) (assign (id tail) 0) (assign (id count) 0) (do
          (sequence (parallel (send (id Full) (== (id count) (id Depth))) (send (id Empty) (== (id count) 0))) (nondet-if
                ((& (< (id count) (id Depth)) (probe (id Enq)))
                  (sequence (recv (id Enq) (array-access (id buf) (id tail))) (assign (id tail) (% (+ (id tail) 1) (id Depth))) (assign (id count) (+ (id count) 1))))
                ((& (> (id count) 0) (probe (id Deq)))
                  (sequence (send (id Deq) (array-access (id buf) (id head))) (assign (id head) (% (+ (id head) 1) (id Depth))) (assign (id count) (- (id count) 1)))))))))))))
  (interface-inst "ByteFIFO" (instantiated-type (id FIFO2) (actuals 4 (id ByteElem)))
)
  (interface-inst "NibbleFIFO" (instantiated-type (id FIFO2) (actuals 8 (id NibbleElem)))
))
