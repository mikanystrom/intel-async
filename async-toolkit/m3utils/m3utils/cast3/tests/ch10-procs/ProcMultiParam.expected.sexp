(cast3-file
  (interface "ProcMultiParam"
    (func-forward "combine"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)) (formal "c" - (nat-unbounded)) (formal "out" + (nat-unbounded)))
      (void-type)))
  (module "ProcMultiParam" (exports "ProcMultiParam")
    (func-def "combine"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)) (formal "c" - (nat-unbounded)) (formal "out" + (nat-unbounded)))
      (void-type)
      (assign (ident "out") (add (add (ident "a") (ident "b")) (ident "c"))))))
