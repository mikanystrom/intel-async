(cast3-file
  (interface "BrandedTypes"
    (type-def addr_a (integer #f #f 32 (0 4294967295)))
    (type-def addr_b (integer #f #f 32 (0 4294967295)))
    (type-opaque T (process-type
        (port A - (id addr_a))
        (port B + (id addr_b)))))
  (module "BrandedTypes" (exports "BrandedTypes")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id a) (id addr_a) none)) (sequence (recv (id A) (id a)) (send (id B) (id a)))))))))))
