(cast3-file
  (interface "MinimalTypes"
    (type-def "single_val" (nat-type (int-lit 0) (int-lit 0)))
    (type-def "one_bit" (bits-type (int-lit 1)))
    (type-opaque "T" (process-type
        (port "N" - (nat-type (int-lit 0) (int-lit 0)))
        (port "B" - (bits-type (int-lit 1)))
        (port "R" + (bool-type)))))
  (module "MinimalTypes" (exports "MinimalTypes")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "n" (nat-type (int-lit 0) (int-lit 0))) (var-decl "b" (bits-type (int-lit 1))) (seq (recv (ident "N") (ident "n")) (recv (ident "B") (ident "b")) (send (ident "R") (eq (ident "n") (int-lit 0)))))))))))
