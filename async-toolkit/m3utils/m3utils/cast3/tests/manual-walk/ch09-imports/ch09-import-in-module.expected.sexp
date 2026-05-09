(cast3-file
  (interface "Lib"
    (const-def VAL 42))
  (interface "M"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "M" (exports "M")
    (import (id Lib))
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (send (id R) 0))))))
