(cast3-file
  (interface "RuntimeLoop"
    (type-opaque T (process-type
        (port Count - (integer #f #f 8 (0 255)))
        (port Sum + (integer #f #f 16 (0 65535))))))
  (module "RuntimeLoop" (exports "RuntimeLoop")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id sum) (integer #f #f 16 (0 65535)) none)) (do
          (#t (sequence (recv (id Count) (id n)) (assign (id sum) 0) (sequential-loop i (range 0 (- (id n) 1)) (assign (id sum) (+ (id sum) (id i)))) (send (id Sum) (id sum)))))))))))
