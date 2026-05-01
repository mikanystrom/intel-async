(cast3-file
  (interface "MultiConsumer"
    (import (id MultiProvider))
    (type-opaque "T" (process-type)))
  (module "MultiConsumer" (exports "MultiConsumer")
    (import (id MultiProvider))
    (reveal (id T) (process
      (subcells
        (chan-decl "ch" (slack 1))
        (instance "provider" (instantiated-type (member-access (id MultiProvider) T) (actuals (id ch)))))))))
