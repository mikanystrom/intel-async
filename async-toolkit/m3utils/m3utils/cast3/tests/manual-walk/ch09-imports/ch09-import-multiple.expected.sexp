(cast3-file
  (interface "A"
    (const-def X 1))
  (interface "B"
    (const-def Y 2))
  (interface "User"
    (import (id A))
    (import (id B))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))))))
