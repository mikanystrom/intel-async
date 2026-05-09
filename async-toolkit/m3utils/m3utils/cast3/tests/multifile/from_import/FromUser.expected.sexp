(cast3-file
  (interface "FromUser"
    (from-import (id SrcTypes) word)
    (type-opaque T (process-type
        (port R + (id word)))))
  (module "FromUser" (exports "FromUser")
    (from-import (id SrcTypes) word)
    (reveal (id T) (process
      (chp
        (send (id R) 0))))))
