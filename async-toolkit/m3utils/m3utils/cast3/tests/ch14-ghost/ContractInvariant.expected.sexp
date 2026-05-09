(cast3-file
  (generic-interface "ContractInvariant" (params (param-nat W))
    (type-opaque T (process-type
        (port Count + (integer #f #f (id W) ()))))
    (ghost-var n (integer #f #f () ()))
    (invariant bounded (< (id n) (** 2 (id W))))))
