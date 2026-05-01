(cast3-file
  (generic-interface "FIFO" (params (param-interface "Elem") (param-nat "Depth"))
    (type-opaque "T" (process-type)))
  (interface "ElemData"
    (type-def "T" (integer #f #f 32 ())))
  (interface-inst "WordFIFO4" (instantiated-type (id FIFO) (actuals (id ElemData) 4))
)
  (interface-inst "WordFIFO8" (instantiated-type (id FIFO) (actuals (id ElemData) 8))
))
