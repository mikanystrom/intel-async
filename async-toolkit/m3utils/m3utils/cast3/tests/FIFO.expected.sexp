(cast3-file
  (generic-interface "FIFO" (params (param-interface "Elem") (param-nat "depth"))
    (type-opaque "T" (process-type
        (port "Enq" - (field-access (ident "Elem") "T"))
        (port "Deq" + (field-access (ident "Elem") "T"))))))
