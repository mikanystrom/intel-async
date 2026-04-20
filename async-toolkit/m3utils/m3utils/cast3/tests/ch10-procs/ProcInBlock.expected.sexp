(cast3-file
  (interface "ProcInBlock"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcInBlock" (exports "ProcInBlock")
    (func-def "scale"
      (formals (formal "v" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "scale") (mul (ident "v") (int-lit 3))))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "scale" (ident "x")))))))))))
