(cast3-file
  (interface "ProcDirInput"
    (func-forward "id"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)))
  (module "ProcDirInput" (exports "ProcDirInput")
    (func-def "id"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "id") (ident "x")))))
