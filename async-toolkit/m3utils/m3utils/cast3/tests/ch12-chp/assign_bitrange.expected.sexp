(cast3-file
  (interface "AssignBitrange"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AssignBitrange" (exports "AssignBitrange")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (bits (id x) 3 0) 0) (send (id R) (id x)))))))))
