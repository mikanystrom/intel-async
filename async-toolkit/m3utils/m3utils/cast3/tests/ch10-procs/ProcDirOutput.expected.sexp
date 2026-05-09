(cast3-file
  (interface "ProcDirOutput"
    (func-forward fill
      (formals (formal "result" + (integer #f #f () ())))
      (void-type)))
  (module "ProcDirOutput" (exports "ProcDirOutput")
    (func-def fill
      (formals (formal "result" + (integer #f #f () ())))
      (void-type)
      (assign (id result) 42))))
