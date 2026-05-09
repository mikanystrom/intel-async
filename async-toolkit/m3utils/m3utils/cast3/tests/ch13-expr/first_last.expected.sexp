(cast3-file
  (interface "FirstLast"
    (type-def state (enum-type idle running done))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "FirstLast" (exports "FirstLast")
    (reveal (id T) (process
      (chp
        (send (id R) (+ (apply (id ord) (first (id state))) (apply (id ord) (last (id state))))))))))
