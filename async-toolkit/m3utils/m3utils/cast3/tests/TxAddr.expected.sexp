(cast3-file
  (interface "TxAddr"
    (type-def "T" (integer #f #f 16 (0 65535))))
  (interface "RxAddr"
    (type-def "T" (integer #f #f 16 (0 65535))))
  (interface "TxPkt"
    (import (id TxAddr))
    (type-def "T" (record-type
        (field "dst" (member-access (id TxAddr) T))
        (field "len" (integer #f #f 11 (0 1500)))
        (field "data" (integer #f #f 64 ())))))
  (interface "RxPkt"
    (import (id RxAddr))
    (type-def "T" (record-type
        (field "src" (member-access (id RxAddr) T))
        (field "len" (integer #f #f 11 (0 1500)))
        (field "data" (integer #f #f 64 ())))))
  (generic-interface "NFIFO" (params (param-nat "Depth") (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (member-access (id Elem) T))
        (port "Deq" + (member-access (id Elem) T)))))
  (module "NFIFO" (exports "NFIFO")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id buf) (array-type (subrange-type 0 (- (id Depth) 1)) (member-access (id Elem) T)) none)) (var1 (decl1 (id head) (integer #f #f () (0 (- (id Depth) 1))) none)) (var1 (decl1 (id tail) (integer #f #f () (0 (- (id Depth) 1))) none)) (var1 (decl1 (id count) (integer #f #f () (0 (id Depth))) none)) (sequence (assign (id head) 0) (assign (id tail) 0) (assign (id count) 0) (do
          (nondet-if
                ((< (id count) (id Depth))
                  (sequence (recv (id Enq) (array-access (id buf) (id tail))) (assign (id tail) (% (+ (id tail) 1) (id Depth))) (assign (id count) (+ (id count) 1))))
                ((> (id count) 0)
                  (sequence (send (id Deq) (array-access (id buf) (id head))) (assign (id head) (% (+ (id head) 1) (id Depth))) (assign (id count) (- (id count) 1))))))))))))
  (interface "NICFront"
    (import (id TxPkt))
    (import (id RxPkt))
    (type-opaque "T" (process-type
        (port "TxIn" - (member-access (id TxPkt) T))
        (port "TxOut" + (member-access (id TxPkt) T))
        (port "RxIn" - (member-access (id RxPkt) T))
        (port "RxOut" + (member-access (id RxPkt) T))))
    (assume "valid_tx" "TxIn packets have len in [1..1500]")
    (assume "valid_rx" "RxIn packets have len in [1..1500]")
    (guarantee "fifo_order" "packets dequeue in enqueue order"))
  (interface-inst "TxFIFO" (instantiated-type (id NFIFO) (actuals 16 (id TxPkt)))
)
  (interface-inst "RxFIFO" (instantiated-type (id NFIFO) (actuals 16 (id RxPkt)))
)
  (module "NICFront" (exports "NICFront")
    (import (id TxFIFO))
    (import (id RxFIFO))
    (reveal (id T) (process
      (subcells
        (instance "txq" (instantiated-type (member-access (id TxFIFO) T) (actuals (id TxIn) (id TxOut))))
        (instance "rxq" (instantiated-type (member-access (id RxFIFO) T) (actuals (id RxIn) (id RxOut)))))))))
