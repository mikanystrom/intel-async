(cast3-file
  (interface "QualifiedTypeLib"
    (type-def word (integer #f #f 32 ())))
  (interface "QualifiedTypeUser"
    (import (id QualifiedTypeLib))
    (type-opaque T (process-type
        (port L - (member-access (id QualifiedTypeLib) word))
        (port R + (member-access (id QualifiedTypeLib) word))))))
