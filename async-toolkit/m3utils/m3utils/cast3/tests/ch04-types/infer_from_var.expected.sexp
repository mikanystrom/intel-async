(cast3-file
  (interface "InferFromVar"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "InferFromVar" (exports "InferFromVar")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (sequence (assign (id a) 42) (assign (id b) (id a)) (send (id R) (id b)))))))))
