(cast3-file
  (interface "EnvBlock"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (do
          (sequence (recv (id L) (id x)) (send (id R) (+ (id x) 1)))))))       (env (named-env "count_test"       (chp
        (chp-block (sequence (var-decl "i" (integer #f #f 8 (0 255))) (sequence (assign (id i) 0) (do
          (nondet-if
                (guard (< (id i) 10)
                  (sequence (send (id L) (id i)) (assign (id i) (+ (id i) 1))))
                (guard (== (id i) 10)
                  (send (id L) 42))))))))) (named-env "zero_test"       (chp
        (send (id L) 0))))))))
