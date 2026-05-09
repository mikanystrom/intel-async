(cast3-file
  (interface "OpsSub"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "OpsSub" (exports "OpsSub")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id c) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id a) 100) (assign (id b) 30) (assign (id c) (- (id a) (id b))) (assign (id c) (- (id c) 0)) (assign (id c) (- 200 (id c))) (send (id R) (id c)))))))))
