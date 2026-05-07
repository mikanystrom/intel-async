(cast3-file
  (interface "EnvBlock"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (sequence (recv (id L) (id x)) (send (id R) (+ (id x) 1))))))       (env (named-env count_test       (chp
        (sequence (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (sequence (assign (id i) 0) (do
          (nondet-if
                (guard (< (id i) 10)
                  (sequence (send (id L) (id i)) (assign (id i) (+ (id i) 1))))
                (guard (== (id i) 10)
                  (send (id L) 42)))))))) (named-env zero_test       (chp
        (send (id L) 0))))))))
