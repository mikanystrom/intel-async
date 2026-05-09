(cast3-file
  (interface "Level3"
    (import (id Level2))
    (type-def T (member-access (id Level2) T))
    (const-def VAL (+ (member-access (id Level2) VAL) 1))))
