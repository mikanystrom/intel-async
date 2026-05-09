(cast3-file
  (interface "Types"
    (type-def word (integer #f #f 32 ())))
  (interface "User"
    (import (id Types))
    (type-opaque T (process-type
        (port L - (member-access (id Types) word))))))
