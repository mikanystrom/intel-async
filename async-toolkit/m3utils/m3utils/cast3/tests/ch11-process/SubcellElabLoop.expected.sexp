(cast3-file
  (generic-interface "SubcellElabLoop" (params (param-nat N))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "SubcellElabLoop" (exports "SubcellElabLoop")
    (reveal (id T) (process
      (subcells
        (chan-decl c (slack 1)))))))
