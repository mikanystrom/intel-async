(cast3-file
  (interface "ProcNested"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcNested" (exports "ProcNested")
    (func-def inner
      (formals (formal "y" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id inner) (* (id y) 2)))
    (func-def outer
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id outer) (+ (apply (id inner) (id x)) 1)))
    (reveal (id T) (process
      (chp
        (send (id R) (apply (id outer) 5)))))))
