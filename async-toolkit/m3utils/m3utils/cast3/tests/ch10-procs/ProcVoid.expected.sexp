(cast3-file
  (interface "ProcVoid"
    (func-forward "do_nothing"
      (formals (formal "x" - (nat-unbounded)))
      (void-type)))
  (module "ProcVoid" (exports "ProcVoid")
    (func-def "do_nothing"
      (formals (formal "x" - (nat-unbounded)))
      (void-type)
      (skip))))
