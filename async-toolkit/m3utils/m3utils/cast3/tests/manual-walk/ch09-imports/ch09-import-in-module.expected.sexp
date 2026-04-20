(cast3-file
  (interface "Lib"
    (const-def "VAL" (int-lit 42)))
  (interface "M"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "M" (exports "M")
    (import (ident "Lib"))
    (reveal (ident "T") (process
      (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))
      (chp
        (send (ident "R") (int-lit 0)))))))
