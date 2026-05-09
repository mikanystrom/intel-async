(cast3-file
  (interface "TransTop"
    (import (id Middle))
    (type-opaque T (process-type
        (port Out + (member-access (id Middle) pair)))))
  (module "TransTop" (exports "TransTop")
    (import (id Middle))
    (reveal (id T) (process
      (chp
        skip)))))
