(cast3-file
  (interface "OpsAnd"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "OpsAnd" (exports "OpsAnd")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (boolean #f) none)) (var1 (decl1 (id b) (boolean #f) none)) (var1 (decl1 (id r) (boolean #f) none)) (sequence (assign (id a) #t) (assign (id b) #f) (assign (id r) (&& (id a) (id b))) (assign (id r) (&& (id a) (id a))) (assign (id r) (&& (id b) (id b))) (assign (id r) (&& #t #t)) (send (id R) (id r)))))))))
