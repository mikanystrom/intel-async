(cast3-file
  (interface "OverflowTruncateBits"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "OverflowTruncateBits" (exports "OverflowTruncateBits")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (sequence (assign (id b) (+ 200 100)) (send (id R) (id b)))))))))
