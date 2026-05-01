(cast3-file
  (interface "Readable"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (interface "ReadWrite"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255)))
        (port "W" - (integer #f #f 8 (0 255))))))
  (module "ReadWrite" (exports "ReadWrite")
    (import (id Readable))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id W) (id x)) (send (id R) (id x)))))))))))
