(cast3-file
  (interface "MultiConsumer"
    (import (ident "MultiProvider"))
    (type-opaque "T" (process-type)))
  (module "MultiConsumer" (exports "MultiConsumer")
    (import (ident "MultiProvider"))
    (reveal (ident "T") (process
      (subcells
        (chan-decl "ch" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "provider"
          (field-access (ident "MultiProvider") "T")
          (bindings (ident "ch"))))))))
