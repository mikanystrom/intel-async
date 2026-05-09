(cast3-file
  (interface "DefaultParamMulti"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "DefaultParamMulti" (exports "DefaultParamMulti")
    (func-def foo
      (formals (formal "z" - (integer #f #f () ())) (formal "x" - (integer #f #f () ()) 0) (formal "y" - (integer #f #f () ()) 1))
      (integer #f #f () ())
      (sequence (eval (apply (id print) (id x))) (eval (apply (id print) (id y))) (eval (apply (id print) (id z))) (assign (id foo) 0)))
    (reveal (id T) (process
      (chp
        (sequence (apply (id foo) 42) (apply (id foo) 30 10 20) (send (id R) 0)))))))
