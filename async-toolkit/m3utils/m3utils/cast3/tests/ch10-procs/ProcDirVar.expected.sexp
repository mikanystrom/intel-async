(cast3-file
  (interface "ProcDirVar"
    (func-forward "increment"
      (formals (formal "x" +- (nat-unbounded)))
      (void-type)))
  (module "ProcDirVar" (exports "ProcDirVar")
    (func-def "increment"
      (formals (formal "x" +- (nat-unbounded)))
      (void-type)
      (assign (ident "x") (add (ident "x") (int-lit 1))))))
