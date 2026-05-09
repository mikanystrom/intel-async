(cast3-file
  (interface "MultiDecl"
    (const-def W 8)
    (type-def word (integer #f #f (id W) ()))
    (type-opaque T (process-type
        (port L - (id word))
        (port R + (id word))))
    (func-forward id
      (formals (formal "x" - (id word)))
      (id word))))
