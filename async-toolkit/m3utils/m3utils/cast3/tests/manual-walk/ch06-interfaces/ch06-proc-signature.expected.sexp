(cast3-file
  (interface "ProcSig"
    (func-forward add
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())))
      (integer #f #f () ()))
    (func-forward nop
      (formals )
      (void-type))))
