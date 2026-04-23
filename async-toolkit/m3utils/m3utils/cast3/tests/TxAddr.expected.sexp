(cast3-file
  (interface "TxAddr"
    (type-def "T" (nat-sugar-type (int-lit 16))))
  (interface "RxAddr"
    (type-def "T" (nat-sugar-type (int-lit 16))))
  (interface "TxPkt"
    (import (ident "TxAddr"))
    (type-def "T" (record-type
        (field "dst" (field-access (ident "TxAddr") "T"))
        (field "len" (nat-type (int-lit 0) (int-lit 1500)))
        (field "data" (bits-type (int-lit 64))))))
  (interface "RxPkt"
    (import (ident "RxAddr"))
    (type-def "T" (record-type
        (field "src" (field-access (ident "RxAddr") "T"))
        (field "len" (nat-type (int-lit 0) (int-lit 1500)))
        (field "data" (bits-type (int-lit 64))))))
  (generic-interface "NFIFO" (params (param-nat "Depth") (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (field-access (ident "Elem") "T"))
        (port "Deq" + (field-access (ident "Elem") "T")))))
  (module "NFIFO" (exports "NFIFO")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "buf" (array-type (subrange-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (field-access (ident "Elem") "T"))) (var-decl "head" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1)))) (var-decl "tail" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1)))) (var-decl "count" (nat-type (int-lit 0) (ident "Depth"))) (seq (assign (ident "head") (int-lit 0)) (assign (ident "tail") (int-lit 0)) (assign (ident "count") (int-lit 0)) (loop
          (sel
                (guard (lt (ident "count") (ident "Depth"))
                  (seq (recv (ident "Enq") (array-access (ident "buf") (ident "tail"))) (assign (ident "tail") (mod (add (ident "tail") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (add (ident "count") (int-lit 1)))))
                (guard (gt (ident "count") (int-lit 0))
                  (seq (send (ident "Deq") (array-access (ident "buf") (ident "head"))) (assign (ident "head") (mod (add (ident "head") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (sub (ident "count") (int-lit 1))))))))))))))
  (interface "NICFront"
    (import (ident "TxPkt"))
    (import (ident "RxPkt"))
    (type-opaque "T" (process-type
        (port "TxIn" - (field-access (ident "TxPkt") "T"))
        (port "TxOut" + (field-access (ident "TxPkt") "T"))
        (port "RxIn" - (field-access (ident "RxPkt") "T"))
        (port "RxOut" + (field-access (ident "RxPkt") "T"))))
    (assume "valid_tx" (string-lit "TxIn packets have len in [1..1500]"))
    (assume "valid_rx" (string-lit "RxIn packets have len in [1..1500]"))
    (guarantee "fifo_order" (string-lit "packets dequeue in enqueue order")))
  (interface-inst "TxFIFO" (instantiated-type (ident "NFIFO") (actuals (int-lit 16) (ident "TxPkt")))
)
  (interface-inst "RxFIFO" (instantiated-type (ident "NFIFO") (actuals (int-lit 16) (ident "RxPkt")))
)
  (module "NICFront" (exports "NICFront")
    (import (ident "TxFIFO"))
    (import (ident "RxFIFO"))
    (reveal (ident "T") (process
      (subcells
        (instance "txq" (instantiated-type (field-access (ident "TxFIFO") "T") (actuals (ident "TxIn") (ident "TxOut"))))
        (instance "rxq" (instantiated-type (field-access (ident "RxFIFO") "T") (actuals (ident "RxIn") (ident "RxOut")))))))))
