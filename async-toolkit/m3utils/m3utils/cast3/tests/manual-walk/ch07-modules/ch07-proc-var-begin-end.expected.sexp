(cast3-file
  (interface "ProcVarBegin"
    (func-forward "compute"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcVarBegin" (exports "ProcVarBegin")
    (func-def "compute"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (seq (var-decl "temp" (nat-unbounded)) (seq (assign (ident "temp") (mul (ident "x") (int-lit 2))) (assign (ident "compute") (ident "temp")))))
    (reveal "T" (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (send (ident "R") (call (ident "compute") (int-lit 21))))))))
