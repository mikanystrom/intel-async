(cast3-file
  (interface "BrandedTypes"
    (type-def "addr_a" (nat-sugar-type (int-lit 32)))
    (type-def "addr_b" (nat-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "A" - (named-type "addr_a"))
        (port "B" + (named-type "addr_b")))))
  (module "BrandedTypes" (exports "BrandedTypes")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "a" (named-type "addr_a")) (recv (ident "A") (ident "a")) (send (ident "B") (ident "a")))))))))
