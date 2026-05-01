(cast3-file
  (interface "Reader"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (interface "Writer"
    (type-opaque "T" (process-type
        (port "W" - (integer #f #f 8 (0 255))))))
  (module "RW" (exports (id Reader) (id Writer))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id W) (id x)) (send (id R) (id x))))))))))
