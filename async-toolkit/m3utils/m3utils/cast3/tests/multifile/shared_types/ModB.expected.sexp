(cast3-file
  (interface "ModB"
    (import "Types")
    (type-opaque "T" (process-type
        (port "Out" + (qualified-type "Types" "word")))))
  (module "ModB" (exports "ModB")
    (import "Types")
    (reveal "T" (process
      (chp
        (send (ident "Out") (int-lit 1)))))))
