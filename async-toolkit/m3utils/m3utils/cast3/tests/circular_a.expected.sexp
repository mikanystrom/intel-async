(cast3-file
  (interface "CircularA"
    (import (id CircularB))
    (type-def "T" (member-access (id CircularB) U))))
