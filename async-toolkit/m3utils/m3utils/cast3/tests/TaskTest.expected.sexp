(cast3-file
  (interface "TaskTest"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "TaskTest" (exports "TaskTest")
    (func-def double
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id double) (* (id x) 2)))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (apply (id double) (id x))))))))))))
