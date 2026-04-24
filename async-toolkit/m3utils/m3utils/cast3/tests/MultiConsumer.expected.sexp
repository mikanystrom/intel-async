(cast3-file
  (interface "MultiConsumer"
    (import (ident "MultiProvider"))
    (type-opaque "T" (process-type)))
  (module "MultiConsumer" (exports "MultiConsumer")
    (import (ident "MultiProvider"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "ch" (slack (int-lit 1)))
        (instance "provider" (instantiated-type (field-access (ident "MultiProvider") "T") (actuals (ident "ch")))))))))
