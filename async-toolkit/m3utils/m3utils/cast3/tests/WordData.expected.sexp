(cast3-file
  (interface "WordData"
    (type-def "T" (bits-type (int-lit 32))))
  (interface "ByteData"
    (type-def "T" (nat-sugar-type (int-lit 8))))
  (generic-interface "FIFO" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (field-access (ident "Elem") "T"))
        (port "Deq" + (field-access (ident "Elem") "T")))))
  (module "FIFO" (exports "FIFO")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (field-access (ident "Elem") "T")) (loop
          (seq (recv (ident "Enq") (ident "x")) (send (ident "Deq") (ident "x"))))))))))
  (interface-inst "WordFIFO" (instantiated-type (ident "FIFO") (actuals (ident "WordData")))
)
  (interface-inst "ByteFIFO" (instantiated-type (ident "FIFO") (actuals (ident "ByteData")))
))
