(cast3-file
  (interface "ProcElabTime"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcElabTime" (exports "ProcElabTime")
    (func-def square
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id square) (* (id x) (id x))))
    (const-def LIMIT (apply (id square) 10))
    (reveal (id T) (process
      (chp
        (send (id R) (id LIMIT)))))))
