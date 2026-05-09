(cast3-file
  (interface "Base"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (interface "Derived"
    (import (id Base))
    (reveal-partial (id T) (member-access (id Base) T))))
