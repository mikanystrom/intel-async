(cast3-file
  (interface "AGFull"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port S + (integer #f #f 9 (0 511)))))
    (ghost-var sum_total (integer #f #f () ()))
    (assume a_range "values on A are in [0..200]")
    (assume b_range "values on B are in [0..55]")
    (guarantee no_overflow "S = A + B for all inputs")
    (guarantee bounded "S <= 255")
    (invariant monotone "sum_total is monotonically increasing"))
  (module "AGFull" (exports "AGFull")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id s) (integer #f #f 9 (0 511)) none)) (sequence (ghost-var-decl "total" (integer #f #f () ())) (ghost-assign (id total) 0) (do
          (#t (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id s) (+ (id a) (id b))) (ghost-assign (id total) (+ (id total) (id s))) (eval (apply (id assert) (<= (id s) 255))) (send (id S) (id s))))))))))))
