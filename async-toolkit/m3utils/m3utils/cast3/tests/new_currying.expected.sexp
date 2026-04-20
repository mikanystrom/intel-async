(cast3-file
  (interface "FIFO" (params (param-interface "Elem") (param-nat "Depth"))
    (type-opaque "T" (process-type)))
  (interface "ElemData"
    (type-def "T" (bits-type (int-lit 32))))
  (derived-interface "WordFIFO4" (instantiated-type (ident "FIFO") (actuals (ident "ElemData") (int-lit 4)))
)
  (derived-interface "WordFIFO8" (instantiated-type (ident "FIFO") (actuals (ident "ElemData") (int-lit 8)))
))
