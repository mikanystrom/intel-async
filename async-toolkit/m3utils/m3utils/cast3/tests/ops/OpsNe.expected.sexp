(cast3-file
  (interface "OpsNe"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "OpsNe" (exports "OpsNe")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id diff) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id r) (boolean #f) none)) (sequence (assign (id a) 5) (assign (id b) 7) (assign (id r) (!= (id a) (id b))) (assign (id r) (!= (id a) 5)) (assign (id r) (!= 0 1)) (send (id R) (id r)))))))))
