(cast3-file
  (interface "ProcMultiName"
    (func-forward swap
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())) (formal "x" + (integer #f #f () ())) (formal "y" + (integer #f #f () ())))
      (void-type)))
  (module "ProcMultiName" (exports "ProcMultiName")
    (func-def swap
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())) (formal "x" + (integer #f #f () ())) (formal "y" + (integer #f #f () ())))
      (void-type)
      (sequence (assign (id x) (id b)) (assign (id y) (id a))))))
