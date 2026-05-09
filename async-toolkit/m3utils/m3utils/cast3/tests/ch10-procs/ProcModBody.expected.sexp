(cast3-file
  (interface "ProcModBody"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcModBody" (exports "ProcModBody")
    (func-def double
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id double) (+ (id x) (id x))))
    (reveal (id T) (process
      (chp
        (send (id R) (apply (id double) 21)))))))
