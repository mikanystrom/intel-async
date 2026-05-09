(cast3-file
  (interface "Adder"
    (type-opaque T (process-type
        (port A - (integer #f #f 32 (0 4294967295)))
        (port B - (integer #f #f 32 (0 4294967295)))
        (port S + (integer #f #f 32 (0 4294967295))))))
  (interface "AdderSpec"
    (ghost-var total (integer #f #f () ()))
    (invariant total_correct "total tracks the running sum of A inputs"))
  (module "Adder" (exports (id Adder) (id AdderSpec))
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id a) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id b) (integer #f #f 32 (0 4294967295)) none)) (sequence (recv (id A) (id a)) (recv (id B) (id b)) (send (id S) (+ (id a) (id b))))))))))))
