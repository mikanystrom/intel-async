(cast3-file
  (interface "MutRecTest"
    (func-forward "is_even"
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f))
    (func-forward "is_odd"
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f))
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "MutRecTest" (exports "MutRecTest")
    (func-def "is_even"
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f)
      (nondet-if
                ((== (id n) 0)
                  (assign (id is_even) #t))
                ((> (id n) 0)
                  (assign (id is_even) (apply (id is_odd) (- (id n) 1))))))
    (func-def "is_odd"
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f)
      (nondet-if
                ((== (id n) 0)
                  (assign (id is_odd) #f))
                ((> (id n) 0)
                  (assign (id is_odd) (apply (id is_even) (- (id n) 1))))))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id result) (integer #f #f 8 (0 255)) none)) (sequence (eval (apply (id assert) (apply (id is_even) 0) "0 is even")) (eval (apply (id assert) (apply (id is_odd) 1) "1 is odd")) (eval (apply (id assert) (apply (id is_even) 4) "4 is even")) (eval (apply (id assert) (apply (id is_odd) 7) "7 is odd")) (eval (apply (id assert) (not (apply (id is_even) 3)) "3 is not even")) (eval (apply (id assert) (not (apply (id is_odd) 6)) "6 is not odd")) (assign (id result) 1) (eval (apply (id print) (id result))) (send (id R) (id result)))))))))
