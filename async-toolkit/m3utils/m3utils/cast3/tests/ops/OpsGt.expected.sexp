(cast3-file
  (interface "OpsGt"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "OpsGt" (exports "OpsGt")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (boolean #f) none)) (sequence (assign (id a) 10) (assign (id b) 5) (assign (id r) (> (id a) (id b))) (assign (id r) (> (id b) (id a))) (assign (id r) (> (id a) (id a))) (send (id R) (id r)))))))))
