(cast3-file
  (interface "ProcRecursive"
    (type-opaque "T" (process-type
        (port "R" + (nat-unbounded)))))
  (module "ProcRecursive" (exports "ProcRecursive")
    (func-def "factorial"
      (formals (formal "n" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "factorial") (cond-expr (eq (ident "n") (int-lit 0)) (int-lit 1) (mul (ident "n") (call "factorial" (sub (ident "n") (int-lit 1)))))))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (call "factorial" (int-lit 5))))))))
