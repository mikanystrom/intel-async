(cast3-file
  (interface "Readable"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (interface "ReadWrite"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255)))
        (port W - (integer #f #f 8 (0 255))))))
  (module "ReadWrite" (exports "ReadWrite")
    (import (id Readable))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id W) (id x)) (send (id R) (id x)))))))))))
