(cast3-file
  (interface "ProcRecursive"
    (type-opaque "T" (process-type
        (port "R" + (nat-unbounded)))))
  (module "ProcRecursive" (exports "ProcRecursive")
    (func-def "factorial"
      (formals (formal "n" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "factorial") (cond-expr (eq (ident "n") (int-lit 0)) (int-lit 1) (mul (ident "n") (call (ident "factorial") (sub (ident "n") (int-lit 1)))))))
    (reveal "T" (process
      (chp
        (send (ident "R") (call (ident "factorial") (int-lit 5))))))))
