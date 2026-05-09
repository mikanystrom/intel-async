(cast3-file
  (interface "Lib"
    (const-def VAL 42)
    (type-def word (integer #f #f 32 ())))
  (interface "User"
    (from-import (id Lib) VAL)
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
