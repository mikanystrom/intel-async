(cast3-file
  (interface "Level2"
    (import (id Level1))
    (type-def T (member-access (id Level1) T))
    (const-def VAL (+ (member-access (id Level1) VAL) 1))))
