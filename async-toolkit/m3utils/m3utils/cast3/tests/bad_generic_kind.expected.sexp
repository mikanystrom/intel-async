(cast3-file
  (generic-interface "FIFO" (params (param-interface "Elem"))
    (type-opaque "T" (process-type
        (port "Enq" - (member-access (id Elem) T))
        (port "Deq" + (member-access (id Elem) T)))))
  (interface-inst "BadInst" (instantiated-type (id FIFO) (actuals 42))
))
