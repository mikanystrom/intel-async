(cast3-file
  (interface "EmptyFormal"
    (func-forward "nop"
      (formals )
      (void-type))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8)))))))
