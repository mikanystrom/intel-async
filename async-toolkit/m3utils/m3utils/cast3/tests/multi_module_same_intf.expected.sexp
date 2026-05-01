(cast3-file
  (interface "Adder"
    (type-opaque "T" (process-type
        (port "A" - (integer #f #f 8 (0 255)))
        (port "B" - (integer #f #f 8 (0 255)))
        (port "S" + (integer #f #f 8 (0 255))))))
  (module "Adder" (exports "Adder")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (send (id S) (+ (id a) (id b)))))))))))
  (module "SaturatingAdder" (exports (id Adder))
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 8 (0 255))) (var-decl "b" (integer #f #f 8 (0 255))) (var-decl "sum" (integer #f #f 16 (0 65535))) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id sum) (+ (id a) (id b))) (nondet-if
                (guard (<= (id sum) 255)
                  (send (id S) (id sum)))
                (guard (> (id sum) 255)
                  (send (id S) 255))))))))))))
