(cast3-file
  (interface "ErrBitrangeOob"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ErrBitrangeOob" (exports "ErrBitrangeOob")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 16 ()) none)) (sequence (assign (id x) 43981) (send (id R) (bits (id x) 31 24)))))))))
