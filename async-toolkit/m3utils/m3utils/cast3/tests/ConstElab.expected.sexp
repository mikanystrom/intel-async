(cast3-file
  (interface "ConstElab"
    (const-def "N" 8)
    (const-def "MASK" (- (** 2 (id N)) 1))
    (const-def "HALF" (/ (id MASK) 2))
    (const-def "MAX" (- (** 2 32) 1))
    (const-def "BIG" (** 2 128))
    (func-def "max"
      (formals (formal "a" - (integer #f #f () ())) (formal "b" - (integer #f #f () ())))
      (integer #f #f () ())
      (nondet-if
                (guard (>= (id a) (id b))
                  (assign (id max) (id a)))
                (guard (< (id a) (id b))
                  (assign (id max) (id b)))))
    (const-def "LIMIT" (apply (id max) 100 255))
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f (id N) ()))
        (port "R" + (integer #f #f (id N) ())))))
  (module "ConstElab" (exports "ConstElab")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id L) (id x)) (nondet-if
                (guard (> (id x) (id HALF))
                  (send (id R) (id MASK)))
                (guard (<= (id x) (id HALF))
                  (send (id R) (id x)))))))))))))
