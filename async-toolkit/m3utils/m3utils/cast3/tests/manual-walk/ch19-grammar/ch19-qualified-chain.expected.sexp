(cast3-file
  (interface "A"
    (type-def T (integer #f #f 8 ())))
  (interface "B"
    (import (id A))
    (type-def S (member-access (id A) T))))
