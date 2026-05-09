(cast3-file
  (interface "OpsMod"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "OpsMod" (exports "OpsMod")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id c) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id a) 100) (assign (id b) 7) (assign (id c) (% (id a) (id b))) (assign (id c) (% 0 5)) (assign (id c) (% 5 1)) (assign (id c) (% 17 5)) (send (id R) (id c)))))))))
