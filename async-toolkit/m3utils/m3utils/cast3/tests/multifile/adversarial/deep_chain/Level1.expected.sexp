(cast3-file
  (interface "Level1"
    (import (id Level0))
    (type-def T (member-access (id Level0) T))
    (const-def VAL (+ (member-access (id Level0) VAL) 1))))
