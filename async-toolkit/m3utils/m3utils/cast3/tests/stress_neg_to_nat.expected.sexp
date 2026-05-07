(cast3-file
  (interface "StressNegNat"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "StressNegNat" (exports "StressNegNat")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id x) (- 1)) (send (id R) (id x)))))))))
