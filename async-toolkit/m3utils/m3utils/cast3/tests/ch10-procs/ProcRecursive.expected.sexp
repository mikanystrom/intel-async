(cast3-file
  (interface "ProcRecursive"
    (type-opaque T (process-type
        (port R + (integer #f #f () ())))))
  (module "ProcRecursive" (exports "ProcRecursive")
    (func-def factorial
      (formals (formal "n" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id factorial) (cond-expr (== (id n) 0) 1 (* (id n) (apply (id factorial) (- (id n) 1))))))
    (reveal (id T) (process
      (chp
        (send (id R) (apply (id factorial) 5)))))))
