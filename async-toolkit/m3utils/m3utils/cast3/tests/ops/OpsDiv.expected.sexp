(cast3-file
  (interface "OpsDiv"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "OpsDiv" (exports "OpsDiv")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id c) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id a) 100) (assign (id b) 7) (assign (id c) (/ (id a) (id b))) (assign (id c) (/ (id c) 1)) (assign (id c) (/ 1000 10)) (send (id R) (id c)))))))))
