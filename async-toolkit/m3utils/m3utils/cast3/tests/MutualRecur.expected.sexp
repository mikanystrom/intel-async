(cast3-file
  (interface "MutualRecur"
    (func-def "is_even"
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f)
      (nondet-if
                (guard (== (id n) 0)
                  (assign (id is_even) #t))
                (guard (> (id n) 0)
                  (assign (id is_even) (apply (id is_odd) (- (id n) 1))))))
    (func-def "is_odd"
      (formals (formal "n" - (integer #f #f () ())))
      (boolean #f)
      (nondet-if
                (guard (== (id n) 0)
                  (assign (id is_odd) #f))
                (guard (> (id n) 0)
                  (assign (id is_odd) (apply (id is_even) (- (id n) 1))))))
    (const-def "FOUR_EVEN" (apply (id is_even) 4))
    (const-def "THREE_ODD" (apply (id is_odd) 3))
    (type-opaque "T" (process-type
        (port "N" - (integer #f #f 8 (0 255)))
        (port "R" + (boolean #f)))))
  (module "MutualRecur" (exports "MutualRecur")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "n" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id N) (id n)) (send (id R) (apply (id is_even) (id n))))))))))))
