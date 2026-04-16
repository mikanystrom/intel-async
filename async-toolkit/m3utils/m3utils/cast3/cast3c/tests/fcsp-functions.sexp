(cast3-file
  (interface "FcspFunctions"
    (func-def "dbl"
      (formals (formal "x"  (nat-sugar-type (int-lit 32))))
      (nat-sugar-type (int-lit 32))
      (assign (ident "dbl") (add (ident "x") (ident "x"))))
    (func-def "add3"
      (formals (formal "a"  (nat-sugar-type (int-lit 32))) (formal "b"  (nat-sugar-type (int-lit 32))) (formal "c"  (nat-sugar-type (int-lit 32))))
      (nat-sugar-type (int-lit 32))
      (assign (ident "add3") (add (add (ident "a") (ident "b")) (ident "c"))))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspFunctions" (exports "FcspFunctions")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (assign (ident "x") (int-lit 131531)) (send (ident "R") (call "dbl" (ident "x"))) (send (ident "R") (call "add3" (ident "x") (int-lit 100) (int-lit 200)))))))))
