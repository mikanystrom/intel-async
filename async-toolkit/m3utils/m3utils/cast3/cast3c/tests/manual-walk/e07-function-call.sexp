(cast3-file
  (interface "E07FunctionCall"
    (func-def "sq"
      (formals (formal "x"  (nat-sugar-type (int-lit 16))))
      (nat-sugar-type (int-lit 32))
      (assign (ident "sq") (mul (ident "x") (ident "x"))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "E07FunctionCall" (exports "E07FunctionCall")
    (reveal "T" (process
      (chp
        (send (ident "R") (call "sq" (int-lit 7))))))))
