(cast3-file
  (interface "BrandedCross"
    (type-def addr (integer #f #f 32 ()))
    (type-def data (integer #f #f 32 ()))
    (type-opaque T (process-type
        (port A - (id addr))
        (port D + (id data)))))
  (module "BrandedCross" (exports "BrandedCross")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (id addr) none)) (var1 (decl1 (id d) (id data) none)) (sequence (recv (id A) (id a)) (assign (id d) (id a)) (send (id D) (id d)))))))))
