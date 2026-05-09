(cast3-file
  (interface "Lib"
    (const-def VAL 42))
  (interface "User"
    (import (id Lib))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
