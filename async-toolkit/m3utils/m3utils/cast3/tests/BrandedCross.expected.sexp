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
        (chp-block (sequence (var-decl "a" (id addr)) (var-decl "d" (id data)) (sequence (recv (id A) (id a)) (assign (id d) (id a)) (send (id D) (id d))))))))))
