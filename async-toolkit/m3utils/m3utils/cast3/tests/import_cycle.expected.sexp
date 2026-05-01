(cast3-file
  (interface "CycleA"
    (import (id CycleB))
    (type-def "T" (member-access (id CycleB) T)))
  (interface "CycleB"
    (import (id CycleA))
    (type-def "T" (member-access (id CycleA) T))))
