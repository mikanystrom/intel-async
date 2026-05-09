(cast3-file
  (interface "EnvBlock"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (id T) (process
      (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))       (env (named-env test1       (chp
        (send (id L) 42))))))))
