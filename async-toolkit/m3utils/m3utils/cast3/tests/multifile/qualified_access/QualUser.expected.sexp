(cast3-file
  (interface "QualUser"
    (import "Defs")
    (type-opaque "T" (process-type
        (port "R" + (qualified-type "Defs" "word")))))
  (module "QualUser" (exports "QualUser")
    (import "Defs")
    (reveal "T" (process
      (chp
        (send (ident "R") (field-access (ident "Defs") "ZERO")))))))
