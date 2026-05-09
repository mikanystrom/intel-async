(cast3-file
  (interface "MutualRecursion"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "MutualRecursion" (exports "MutualRecursion")
    (func-def is_even
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f)
      (assign (id is_even) (cond-expr (== (id n) 0) #t (apply (id is_odd) (- (id n) 1)))))
    (func-def is_odd
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f)
      (assign (id is_odd) (cond-expr (== (id n) 0) #f (apply (id is_even) (- (id n) 1)))))
    (reveal (id T) (process
      (chp
        (send (id R) (apply (id b2i) (apply (id is_even) 6))))))))
