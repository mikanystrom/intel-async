(cast3-file
  (interface "ProcImpl"
    (func-forward "dbl"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8)))
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcImpl" (exports "ProcImpl")
    (func-def "dbl"
      (formals (formal "x" - (nat-sugar-type (int-lit 8))))
      (nat-sugar-type (int-lit 8))
      (assign (ident "dbl") (add (ident "x") (ident "x"))))
    (reveal (ident "T") (process
      (process-type
        (port "L" - (nat-sugar-type (int-lit 8)))
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (chp-block (seq (var-decl "x" (nat-sugar-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (call "dbl" (ident "x")))))))))))
