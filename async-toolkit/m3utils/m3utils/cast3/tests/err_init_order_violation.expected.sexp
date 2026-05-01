(cast3-file
  (interface "ErrInitOrder"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ErrInitOrder" (exports "ErrInitOrder")
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "y" (integer #f #f 8 (0 255))) (sequence (assign (id y) (id x)) (assign (id x) 42) (send (id R) (id y))))))))))
