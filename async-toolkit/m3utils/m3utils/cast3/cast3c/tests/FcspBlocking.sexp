(cast3-file
  (interface "FcspBlocking"
    (type-opaque "T" (process-type
        (port "L" - (nat-sugar-type (int-lit 32)))
        (port "M" - (nat-sugar-type (int-lit 32)))
        (port "R" + (nat-sugar-type (int-lit 32))))))
  (module "FcspBlocking" (exports "FcspBlocking")
    (reveal "T" (process
      (chp
        (seq (var-decl "lo" (nat-sugar-type (int-lit 32))) (var-decl "hi" (nat-sugar-type (int-lit 32))) (var-decl "x" (nat-sugar-type (int-lit 32))) (recv (ident "L") (ident "lo")) (recv (ident "L") (ident "hi")) (recv (ident "M") (ident "x")) (print (ident "x")) (send (ident "R") (ident "x"))))))))
