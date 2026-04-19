(cast3-file
  (interface "WordData"
    (type-def "T" (bits-type (int-lit 32))))
  (interface "ByteData"
    (type-def "T" (nat-sugar-type (int-lit 8))))
  (generic-interface "FIFO" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (qualified-type "Elem" "T"))
        (port "Deq" + (qualified-type "Elem" "T")))))
  (generic-module "FIFO" (params (param-interface "Elem")) (exports "FIFO")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (qualified-type "Elem" "T")) (loop
          (seq (recv (ident "Enq") (ident "x")) (send (ident "Deq") (ident "x")))))))))
  (interface-inst "WordFIFO" "FIFO" (actuals (ident "WordData")))
  (interface-inst "ByteFIFO" "FIFO" (actuals (ident "ByteData"))))
