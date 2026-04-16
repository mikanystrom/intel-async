(cast3-file
  (interface "B14Procedure"
    (func-def "dbl"
      (formals (formal "x"  (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (assign (ident "dbl") (add (ident "x") (ident "x"))))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "B14Procedure" (exports "B14Procedure")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (recv (ident "L") (ident "x")) (send (ident "R") (call "dbl" (ident "x")))))))))
