(cast3-file
  (interface "MultiConsumer"
    (import (ident "MultiProvider"))
    (type-opaque "T" (process-type)))
  (module "MultiConsumer" (exports "MultiConsumer")
    (import (ident "MultiProvider"))
    (reveal (ident "T") (process
      (subcells
        (instance "ch" (channel-type (nat-sugar-type (int-lit 8))))
        (instance "provider" (instantiated-type (field-access (ident "MultiProvider") "T") (actuals (ident "ch")))))))))
