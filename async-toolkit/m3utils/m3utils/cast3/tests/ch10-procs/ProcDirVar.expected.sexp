(cast3-file
  (interface "ProcDirVar"
    (func-forward increment
      (formals (formal "x" +- (integer #f #f () ())))
      (void-type)))
  (module "ProcDirVar" (exports "ProcDirVar")
    (func-def increment
      (formals (formal "x" +- (integer #f #f () ())))
      (void-type)
      (assign (id x) (+ (id x) 1)))))
