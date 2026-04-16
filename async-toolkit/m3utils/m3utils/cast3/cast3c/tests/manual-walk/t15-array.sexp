(cast3-file
  (interface "T15Array"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "T15Array" (exports "T15Array")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (array-type (int-lit 0) (int-lit 3) (nat-sugar-type (int-lit 8)))) (assign (array-access (ident "a") (int-lit 0)) (int-lit 42)) (send (ident "R") (array-access (ident "a") (int-lit 0)))))))))
