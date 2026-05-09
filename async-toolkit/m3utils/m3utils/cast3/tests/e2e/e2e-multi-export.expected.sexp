(cast3-file
  (interface "MultiExp"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port S + (integer #f #f 16 (0 65535))))))
  (interface "MultiExpSpec"
    (ghost-var sum_count (integer #f #f () ()))
    (guarantee counted (>= (id sum_count) 0)))
  (module "MultiExp" (exports (id MultiExp) (id MultiExpSpec))
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id result) (integer #f #f 16 (0 65535)) none)) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id result) (+ (id a) (id b))) (eval (apply (id assert) (== (id result) (+ (id a) (id b))) "sum correct")) (send (id S) (id result)))))))))))
