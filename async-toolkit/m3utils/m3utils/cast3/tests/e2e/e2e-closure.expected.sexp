(cast3-file
  (interface "ClosureTest"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 (0 65535))))))
  (module "ClosureTest" (exports "ClosureTest")
    (func-def add_bias
      (formals (formal "x" - (integer #f #f 16 (0 65535))) (formal "bias" - (integer #f #f 16 (0 65535))))
      (integer #f #f 16 (0 65535))
      (assign (id add_bias) (+ (id x) (id bias))))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id bias) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id a) (integer #f #f 16 (0 65535)) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id bias) 100) (assign (id a) (apply (id add_bias) 42 (id bias))) (eval (apply (id assert) (== (id a) 142) "42 + 100 = 142")) (assign (id bias) 200) (assign (id b) (apply (id add_bias) 42 (id bias))) (eval (apply (id assert) (== (id b) 242) "42 + 200 = 242")) (eval (apply (id print) (id a))) (eval (apply (id print) (id b))) (send (id R) (id b)))))))))
