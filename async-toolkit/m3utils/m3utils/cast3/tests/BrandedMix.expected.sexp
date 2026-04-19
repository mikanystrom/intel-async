(cast3-file
  (interface "BrandedMix"
    (type-def "raw_addr" (nat-sugar-type (int-lit 32)))
    (type-def "virt_addr" (nat-sugar-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "R" - (named-type "raw_addr"))
        (port "V" + (named-type "virt_addr")))))
  (module "BrandedMix" (exports "BrandedMix")
    (reveal "T" (process
      (chp
        (loop
          (seq (var-decl "r" (named-type "raw_addr")) (recv (ident "R") (ident "r")) (send (ident "V") (ident "r")))))))))
