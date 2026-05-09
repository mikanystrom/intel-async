(cast3-file
  (interface "EnvBlock"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (* (id x) 2)))))))       (env (named-env test_double       (chp
        (sequence (send (id L) 5) (sequence (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (recv (id R) (id y)) (eval (apply (id assert) (== (id y) 10)))))))))))))
