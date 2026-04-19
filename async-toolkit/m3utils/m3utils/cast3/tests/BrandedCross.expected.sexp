(cast3-file
  (interface "BrandedCross"
    (type-def "addr" (bits-type (int-lit 32)))
    (type-def "data" (bits-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "A" - (named-type "addr"))
        (port "D" + (named-type "data")))))
  (module "BrandedCross" (exports "BrandedCross")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (named-type "addr")) (var-decl "d" (named-type "data")) (recv (ident "A") (ident "a")) (assign (ident "d") (ident "a")) (send (ident "D") (ident "d"))))))))
