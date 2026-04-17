(cast3-file
  (interface "TxAddr"
    (type-def "T" (nat-sugar-type (int-lit 16))))
  (interface "RxAddr"
    (type-def "T" (nat-sugar-type (int-lit 16))))
  (interface "TxPkt"
    (import "TxAddr")
    (type-def "T" (record-type
        (field "dst" (qualified-type "TxAddr" "T"))
        (field "len" (nat-type (int-lit 0) (int-lit 1500)))
        (field "data" (bits-type (int-lit 64))))))
  (interface "RxPkt"
    (import "RxAddr")
    (type-def "T" (record-type
        (field "src" (qualified-type "RxAddr" "T"))
        (field "len" (nat-type (int-lit 0) (int-lit 1500)))
        (field "data" (bits-type (int-lit 64))))))
  (generic-interface "NFIFO" (params (param-nat "Depth") (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (qualified-type "Elem" "T"))
        (port "Deq" + (qualified-type "Elem" "T")))))
  (generic-module "NFIFO" (params (param-nat "Depth") (param-interface "Elem")) (exports "NFIFO")
    (reveal "T" (process
      (chp
        (seq (var-decl "buf" (array-type (int-lit 0) (sub (ident "Depth") (int-lit 1)) (qualified-type "Elem" "T"))) (var-decl-init "head" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (int-lit 0)) (var-decl-init "tail" (nat-type (int-lit 0) (sub (ident "Depth") (int-lit 1))) (int-lit 0)) (var-decl-init "count" (nat-type (int-lit 0) (ident "Depth")) (int-lit 0)) (chp-block (loop
          (sel
                (guard (lt (ident "count") (ident "Depth"))
                  (seq (recv (ident "Enq") (array-access (ident "buf") (ident "tail"))) (assign (ident "tail") (mod (add (ident "tail") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (add (ident "count") (int-lit 1)))))
                (guard (gt (ident "count") (int-lit 0))
                  (seq (send (ident "Deq") (array-access (ident "buf") (ident "head"))) (assign (ident "head") (mod (add (ident "head") (int-lit 1)) (ident "Depth"))) (assign (ident "count") (sub (ident "count") (int-lit 1)))))))))))))
  (interface "NICFront"
    (import "TxPkt")
    (import "RxPkt")
    (type-opaque "T" (process-type
        (port "TxIn" - (qualified-type "TxPkt" "T"))
        (port "TxOut" + (qualified-type "TxPkt" "T"))
        (port "RxIn" - (qualified-type "RxPkt" "T"))
        (port "RxOut" + (qualified-type "RxPkt" "T"))))
    (assume "valid_tx" (string-lit "TxIn packets have len in [1..1500]"))
    (assume "valid_rx" (string-lit "RxIn packets have len in [1..1500]"))
    (guarantee "fifo_order" (string-lit "packets dequeue in enqueue order")))
  (module "NICFront" (exports "NICFront")
    (import "NFIFO")
    (import "TxPkt")
    (import "RxPkt")
    (reveal "T" (process
      (subcells
        (instance "txq"
          (qualified-type "NFIFO" "T")
          (actuals (int-lit 16) (ident "TxPkt"))
          (bindings (ident "TxIn") (ident "TxOut")))
        (instance "rxq"
          (qualified-type "NFIFO" "T")
          (actuals (int-lit 16) (ident "RxPkt"))
          (bindings (ident "RxIn") (ident "RxOut"))))))))
