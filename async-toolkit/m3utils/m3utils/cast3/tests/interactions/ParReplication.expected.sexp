(cast3-file
  (interface "ParReplication"
    (type-opaque T (process-type
        (port R + (array-type (subrange-type 0 3) (port-type (integer #f #f 8 (0 255))))))))
  (module "ParReplication" (exports "ParReplication")
    (reveal (id T) (process
      (chp
        (parallel-loop i (range 0 (- 4 1)) (send (array-access (id R) (id i)) (id i))))))))
