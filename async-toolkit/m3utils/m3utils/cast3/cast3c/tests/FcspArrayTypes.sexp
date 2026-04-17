(cast3-file
  (interface "FcspArrayTypes"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "FcspArrayTypes" (exports "FcspArrayTypes")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (array-type (int-lit 0) (int-lit 3) (nat-sugar-type (int-lit 8)))) (assign (array-access (ident "x") (int-lit 0)) (int-lit 1)) (assign (array-access (ident "x") (int-lit 1)) (int-lit 2)) (assign (array-access (ident "x") (int-lit 2)) (int-lit 3)) (assign (array-access (ident "x") (int-lit 3)) (int-lit 4)) (send (ident "R") (array-access (ident "x") (int-lit 0))) (send (ident "R") (array-access (ident "x") (int-lit 1))) (send (ident "R") (array-access (ident "x") (int-lit 2))) (send (ident "R") (array-access (ident "x") (int-lit 3)))))))))
