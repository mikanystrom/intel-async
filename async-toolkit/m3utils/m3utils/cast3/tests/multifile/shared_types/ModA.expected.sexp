(cast3-file
  (interface "ModA"
    (import "Types")
    (type-opaque "T" (process-type
        (port "Out" + (qualified-type "Types" "word")))))
  (module "ModA" (exports "ModA")
    (import "Types")
    (reveal "T" (process
      (chp
        (send (ident "Out") (int-lit 0)))))))
