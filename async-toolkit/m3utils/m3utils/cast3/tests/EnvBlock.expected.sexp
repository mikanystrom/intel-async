(cast3-file
  (interface "EnvBlock"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (loop
          (seq (recv (id L) (id x)) (send (id R) (+ (id x) 1)))))))       (env (named-env "count_test"       (chp
        (chp-block (seq (var-decl "i" (integer #f #f 8 (0 255))) (seq (assign (id i) 0) (loop
          (sel
                (guard (< (id i) 10)
                  (seq (send (id L) (id i)) (assign (id i) (+ (id i) 1))))
                (guard (== (id i) 10)
                  (send (id L) 42))))))))) (named-env "zero_test"       (chp
        (send (id L) 0))))))))
