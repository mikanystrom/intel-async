(cast3-file
  (interface "ProcMultiName"
    (func-forward "swap"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)) (formal "x" + (nat-unbounded)) (formal "y" + (nat-unbounded)))
      (void-type)))
  (module "ProcMultiName" (exports "ProcMultiName")
    (func-def "swap"
      (formals (formal "a" - (nat-unbounded)) (formal "b" - (nat-unbounded)) (formal "x" + (nat-unbounded)) (formal "y" + (nat-unbounded)))
      (void-type)
      (seq (assign (ident "x") (ident "b")) (assign (ident "y") (ident "a"))))))
