(cast3-file
  (interface "ProcParenBody"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcParenBody" (exports "ProcParenBody")
    (func-def "triple"
      (formals (formal "x" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "triple") (mul (ident "x") (int-lit 3))))
    (reveal "(ident "T")" (process
      (chp
        (send (ident "R") (call "triple" (int-lit 7))))))))
