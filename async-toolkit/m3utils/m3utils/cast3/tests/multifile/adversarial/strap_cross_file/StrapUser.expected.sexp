(cast3-file
  (interface "StrapUser"
    (import (ident "Strapped"))
    (type-opaque "T" (process-type)))
  (module "StrapUser" (exports "StrapUser")
    (import (ident "Strapped"))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (subcells
        (chan-decl "ch1" (channel-type (bits-type (int-lit 8))))
        (chan-decl "ch2" (channel-type (bits-type (int-lit 8))))
        (new-instance "s0"
          (field-access (ident "Strapped") "T")
          (bindings (int-lit 3) (ident "ch1") (ident "ch2"))))))))
