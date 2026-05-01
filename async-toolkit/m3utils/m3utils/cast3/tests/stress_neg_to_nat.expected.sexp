(cast3-file
  (interface "StressNegNat"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "StressNegNat" (exports "StressNegNat")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (seq (assign (id x) (- 1)) (send (id R) (id x))))))))))
