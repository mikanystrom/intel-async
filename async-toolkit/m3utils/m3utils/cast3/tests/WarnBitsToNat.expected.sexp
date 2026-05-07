(cast3-file
  (interface "WarnBitsToNat"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "WarnBitsToNat" (exports "WarnBitsToNat")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (assign (id x) 200) (assign (id y) (id x)) (send (id R) (id y)))))))))
