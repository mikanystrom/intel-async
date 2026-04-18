(cast3-file
  (interface "ProcDirOutput"
    (func-forward "fill"
      (formals (formal "result" + (nat-unbounded)))
      (void-type)))
  (module "ProcDirOutput" (exports "ProcDirOutput")
    (func-def "fill"
      (formals (formal "result" + (nat-unbounded)))
      (void-type)
      (assign (ident "result") (int-lit 42)))))
