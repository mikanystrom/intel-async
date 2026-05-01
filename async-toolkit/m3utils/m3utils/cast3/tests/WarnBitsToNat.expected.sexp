(cast3-file
  (interface "WarnBitsToNat"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "WarnBitsToNat" (exports "WarnBitsToNat")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (var-decl "y" (integer #f #f 8 (0 255))) (sequence (assign (id x) 200) (assign (id y) (id x)) (send (id R) (id y))))))))))
