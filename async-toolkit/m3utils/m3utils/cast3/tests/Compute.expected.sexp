(cast3-file
  (interface "Compute"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "S" + (integer #f #f 8 (0 255))))))
  (interface "Debug"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "S" + (integer #f #f 8 (0 255))))))
  (module "ComputeImpl" (exports (id Compute) (id Debug))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (eval (apply (id print) (id a))) (eval (apply (id print) (id b))) (send (id S) (+ (id a) (id b))))))))))))
