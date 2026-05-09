(cast3-file
  (interface "InferArithInt"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "InferArithInt" (exports "InferArithInt")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 16 (0 65535))))
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id a) 200) (assign (id b) (+ (id a) (id a))) (send (id R) (id b)))))))))
