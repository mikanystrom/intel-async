(cast3-file
  (interface "BrandedCross"
    (type-def "addr" (bits-type (int-lit 32)))
    (type-def "data" (bits-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "A" - (ident "addr"))
        (port "D" + (ident "data")))))
  (module "BrandedCross" (exports "BrandedCross")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (ident "addr")) (var-decl "d" (ident "data")) (seq (recv (ident "A") (ident "a")) (assign (ident "d") (ident "a")) (send (ident "D") (ident "d"))))))))))
