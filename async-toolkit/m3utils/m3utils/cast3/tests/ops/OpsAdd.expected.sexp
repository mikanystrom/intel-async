(cast3-file
  (interface "OpsAdd"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "OpsAdd" (exports "OpsAdd")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id c) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id a) 5) (assign (id b) 3) (assign (id c) (+ (id a) (id b))) (assign (id c) (+ (id c) 0)) (assign (id c) (+ (id c) 100)) (assign (id c) (+ 0 (id c))) (send (id R) (id c)))))))))
