(cast3-file
  (interface "FcspConstant"
    (type-opaque "T" (process-type)))
  (module "FcspConstant" (exports "FcspConstant")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (nat-sugar-type (int-lit 32))) (var-decl "y" (nat-sugar-type (int-lit 32))) (assign (ident "y") (int-lit 32)) (assign (ident "x") (ident "y")) (print (ident "x"))))))))
