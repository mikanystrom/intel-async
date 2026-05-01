(cast3-file
  (generic-interface "FIFO" (params (param-interface "Elem") (param-nat "depth"))
    (type-opaque "T" (process-type
        (port "Enq" - (member-access (id Elem) T))
        (port "Deq" + (member-access (id Elem) T))))))
