(cast3-file
  (interface "OverflowCheckedNat"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "OverflowCheckedNat" (exports "OverflowCheckedNat")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (sequence (assign (id a) 100) (send (id R) (id a)))))))))
