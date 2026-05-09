(cast3-file
  (interface "Lib"
    (const-def A 1)
    (const-def B 2))
  (interface "User"
    (from-import (id Lib) A)
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
