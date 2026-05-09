(cast3-file
  (interface "QualUser"
    (import (id Defs))
    (type-opaque T (process-type
        (port R + (member-access (id Defs) word)))))
  (module "QualUser" (exports "QualUser")
    (import (id Defs))
    (reveal (id T) (process
      (chp
        (send (id R) (member-access (id Defs) ZERO)))))))
