(cast3-file
  (interface "ProcDirInput"
    (func-forward id
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())))
  (module "ProcDirInput" (exports "ProcDirInput")
    (func-def id
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id id) (id x)))))
