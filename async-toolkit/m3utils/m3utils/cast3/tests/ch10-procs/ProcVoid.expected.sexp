(cast3-file
  (interface "ProcVoid"
    (func-forward do_nothing
      (formals (formal "x" - (integer #f #f () ())))
      (void-type)))
  (module "ProcVoid" (exports "ProcVoid")
    (func-def do_nothing
      (formals (formal "x" - (integer #f #f () ())))
      (void-type)
      skip)))
