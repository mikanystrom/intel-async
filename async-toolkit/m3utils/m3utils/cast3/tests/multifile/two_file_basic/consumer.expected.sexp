(cast3-file
  (interface "Consumer"
    (import (ident "Provider"))
    (type-opaque "T" (process-type)))
  (module "Consumer" (exports "Consumer")
    (import (ident "Provider"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (subcells
        (chan-decl "ch" (channel-type (nat-sugar-type (int-lit 8))))
        (new-instance "p"
          (field-access (ident "Provider") "T")
          (bindings (ident "ch"))))))))
