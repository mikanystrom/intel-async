(cast3-file
  (interface "StrapOOR"
    (type-opaque "T" (process-type
        (strap-port "Pos" - (integer #f #f 5 (0 31)))
        (port "In" - (integer #f #f 8 ()))
        (port "Out" + (integer #f #f 8 ())))))
  (module "StrapOOR" (exports "StrapOOR")
    (reveal (id T) (process
      (subcells
        (chan-decl "ch1" (slack 1))
        (chan-decl "ch2" (slack 1))
        (instance "s0" (instantiated-type (member-access (id StrapOOR) T) (actuals 32 (id ch1) (id ch2)))))))))
