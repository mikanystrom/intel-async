(cast3-file
  (generic-interface "FIFO" (params (param-interface "Elem") (param-nat "depth"))
    (type-opaque "T" (process-type
        (port "Enq" - (qualified-type "Elem" "T"))
        (port "Deq" + (qualified-type "Elem" "T"))))))
