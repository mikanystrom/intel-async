(cast3-file
  (interface "RuntimeLoop"
    (type-opaque "T" (process-type
        (port "Count" - (integer #f #f 8 (0 255)))
        (port "Sum" + (integer #f #f 16 (0 65535))))))
  (module "RuntimeLoop" (exports "RuntimeLoop")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "n" (integer #f #f 8 (0 255))) (var-decl "sum" (integer #f #f 16 (0 65535))) (do
          (sequence (recv (id Count) (id n)) (assign (id sum) 0) (sequential-loop "i" (range 0 (- (id n) 1)) (assign (id sum) (+ (id sum) (id i)))) (send (id Sum) (id sum)))))))))))
