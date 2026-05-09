(cast3-file
  (interface "Contracts"
    (ghost-var n (integer #f #f () ()))
    (assume bounded (< (id n) 256))
    (guarantee positive (>= (id n) 0))
    (invariant stable (== (id n) (id n)))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))))))
