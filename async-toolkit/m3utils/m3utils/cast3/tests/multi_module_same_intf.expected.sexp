(cast3-file
  (interface "Adder"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 (0 255)))
        (port B - (integer #f #f 8 (0 255)))
        (port S + (integer #f #f 8 (0 255))))))
  (module "Adder" (exports "Adder")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (send (id S) (+ (id a) (id b))))))))))
  (module "SaturatingAdder" (exports (id Adder))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id sum) (integer #f #f 16 (0 65535)) none)) (do
          (sequence (recv (id A) (id a)) (recv (id B) (id b)) (assign (id sum) (+ (id a) (id b))) (nondet-if
                (guard (<= (id sum) 255)
                  (send (id S) (id sum)))
                (guard (> (id sum) 255)
                  (send (id S) 255)))))))))))
