(cast3-file
  (interface "EnvMultiple"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "EnvMultiple" (exports "EnvMultiple")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (id x)))))))       (env (named-env test_zero       (chp
        (sequence (send (id L) 0) (recv-discard (id R))))) (named-env test_max       (chp
        (sequence (send (id L) 255) (recv-discard (id R))))))))))
