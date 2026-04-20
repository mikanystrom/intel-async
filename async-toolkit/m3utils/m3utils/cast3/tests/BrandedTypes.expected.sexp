(cast3-file
  (interface "BrandedTypes"
    (type-def "addr_a" (nat-sugar-type (int-lit 32)))
    (type-def "addr_b" (nat-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "A" - (ident "addr_a"))
        (port "B" + (ident "addr_b")))))
  (module "BrandedTypes" (exports "BrandedTypes")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (ident "addr_a")) (loop
          (seq (recv (ident "A") (ident "a")) (send (ident "B") (ident "a")))))))))))
=======
    (reveal (ident "T") (process
      (chp
        (loop
          (chp-block (seq (var-decl "a" (ident "addr_a")) (seq (recv (ident "A") (ident "a")) (send (ident "B") (ident "a")))))))))))
>>>>>>> origin/csp-decomposition
