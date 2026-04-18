(cast3-file
  (interface "ProcAllDirs"
    (func-forward "transform"
      (formals (formal "input" - (nat-unbounded)) (formal "output" + (nat-unbounded)) (formal "state" +- (nat-unbounded)))
      (void-type)))
  (module "ProcAllDirs" (exports "ProcAllDirs")
    (func-def "transform"
      (formals (formal "input" - (nat-unbounded)) (formal "output" + (nat-unbounded)) (formal "state" +- (nat-unbounded)))
      (void-type)
      (seq (assign (ident "output") (add (ident "input") (ident "state"))) (assign (ident "state") (add (ident "state") (int-lit 1)))))))
