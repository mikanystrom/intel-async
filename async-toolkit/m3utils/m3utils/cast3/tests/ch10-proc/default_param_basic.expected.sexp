(cast3-file
  (interface "DefaultParam"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "DefaultParam" (exports "DefaultParam")
    (func-def "add"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))) (formal "y" - (nat-sugar-type (int-lit 8)) (int-lit 1)))
      (nat-sugar-type (int-lit 8))
      (assign (ident "add") (add (ident "x") (ident "y"))))
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "v" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "v")) (send (ident "R") (call "add" (ident "v") (int-lit 2))) (recv (ident "L") (ident "v")) (send (ident "R") (call "add" (ident "v")))))))))))
