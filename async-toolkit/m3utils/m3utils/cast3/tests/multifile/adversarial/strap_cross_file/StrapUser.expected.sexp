(cast3-file
  (interface "StrapUser"
    (import (ident "Strapped"))
    (type-opaque "T" (process-type)))
  (module "StrapUser" (exports "StrapUser")
    (import (ident "Strapped"))
    (reveal (ident "T") (process
      (subcells
        (instance "ch1" (channel-type (bits-type (int-lit 8))))
        (instance "ch2" (channel-type (bits-type (int-lit 8))))
        (instance "s0" (instantiated-type (field-access (ident "Strapped") "T") (actuals (int-lit 3) (ident "ch1") (ident "ch2")))))))))
