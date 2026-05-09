(cast3-file
  (interface "Level4"
    (import (id Level3))
    (type-def T (member-access (id Level3) T))
    (const-def VAL (+ (member-access (id Level3) VAL) 1))))
