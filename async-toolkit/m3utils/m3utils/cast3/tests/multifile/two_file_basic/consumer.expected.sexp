(cast3-file
  (interface "Consumer"
    (import (id Provider))
    (type-opaque T (process-type)))
  (module "Consumer" (exports "Consumer")
    (import (id Provider))
    (reveal (id T) (process
      (subcells
        (chan-decl ch (slack 1))
        (instance p (instantiated-type (member-access (id Provider) T) (actuals (id ch)))))))))
