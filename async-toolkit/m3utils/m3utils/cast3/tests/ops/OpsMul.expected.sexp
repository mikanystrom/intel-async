(cast3-file
  (interface "OpsMul"
    (type-opaque T (process-type
        (port R + (integer #f #f 32 (0 4294967295))))))
  (module "OpsMul" (exports "OpsMul")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id b) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id c) (integer #f #f 32 (0 4294967295)) none)) (sequence (assign (id a) 7) (assign (id b) 11) (assign (id c) (* (id a) (id b))) (assign (id c) (* (id c) 1)) (assign (id c) (* (id c) 0)) (assign (id c) (* 2 3)) (send (id R) (id c)))))))))
