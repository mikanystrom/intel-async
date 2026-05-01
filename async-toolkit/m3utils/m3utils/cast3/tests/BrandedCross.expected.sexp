(cast3-file
  (interface "BrandedCross"
    (type-def "addr" (integer #f #f 32 ()))
    (type-def "data" (integer #f #f 32 ()))
    (type-opaque "T" (process-type
        (port "A" - (id addr))
        (port "D" + (id data)))))
  (module "BrandedCross" (exports "BrandedCross")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "a" (id addr)) (var-decl "d" (id data)) (seq (recv (id A) (id a)) (assign (id d) (id a)) (send (id D) (id d))))))))))
