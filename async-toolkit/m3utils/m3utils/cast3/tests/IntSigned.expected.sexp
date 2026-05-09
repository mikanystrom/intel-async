(cast3-file
  (interface "IntSigned"
    (type-def small (integer #f #t () ((- 128) 127)))
    (type-def wide (integer #f #t 32 (-2147483648 2147483647)))
    (type-opaque T (process-type
        (port A - (id small))
        (port B + (id wide)))))
  (module "IntSigned" (exports "IntSigned")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #t () ((- 128) 127)) none)) (var1 (decl1 (id b) (integer #f #t 32 (-2147483648 2147483647)) none)) (do
          (#t (sequence (recv (id A) (id a)) (assign (id b) (id a)) (assign (id b) (- (id a))) (assign (id b) (+ (id a) 100)) (assign (id b) (* (id a) (id a))) (send (id B) (id b)))))))))))
