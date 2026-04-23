(cast3-file
  (interface "Consumer"
    (import (ident "Provider"))
    (type-opaque "T" (process-type)))
  (module "Consumer" (exports "Consumer")
    (import (ident "Provider"))
    (reveal (ident "T") (process
      (subcells
        (instance "ch" (channel-type (nat-sugar-type (int-lit 8))))
        (instance "p" (instantiated-type (field-access (ident "Provider") "T") (actuals (ident "ch")))))))))
