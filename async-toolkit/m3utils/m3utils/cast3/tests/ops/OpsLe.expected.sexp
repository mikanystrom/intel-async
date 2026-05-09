(cast3-file
  (interface "OpsLe"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "OpsLe" (exports "OpsLe")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (boolean #f) none)) (sequence (assign (id a) 5) (assign (id b) 10) (assign (id r) (<= (id a) (id b))) (assign (id r) (<= (id b) (id a))) (assign (id r) (<= (id a) (id a))) (assign (id r) (<= 5 5)) (send (id R) (id r)))))))))
