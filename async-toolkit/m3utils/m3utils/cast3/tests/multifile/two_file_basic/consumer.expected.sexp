(cast3-file
  (interface "Consumer"
    (import (ident "Provider"))
    (type-opaque "T" (process-type)))
  (module "Consumer" (exports "Consumer")
    (import (ident "Provider"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "ch" (slack (int-lit 1)))
        (instance "p" (instantiated-type (field-access (ident "Provider") "T") (actuals (ident "ch")))))))))
