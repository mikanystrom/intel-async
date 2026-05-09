(cast3-file
  (interface "GhostVarIntf"
    (ghost-var total (integer #f #f () ()))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))))))
