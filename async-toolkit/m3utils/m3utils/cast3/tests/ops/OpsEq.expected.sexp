(cast3-file
  (interface "OpsEq"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "OpsEq" (exports "OpsEq")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id diff) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id r) (boolean #f) none)) (sequence (assign (id a) 5) (assign (id b) 5) (assign (id r) (== (id a) (id b))) (assign (id r) (== (id a) 5)) (assign (id r) (== 0 0)) (send (id R) (id r)))))))))
