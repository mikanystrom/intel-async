(cast3-file
  (interface "ProcessChpEnv"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessChpEnv" (exports "ProcessChpEnv")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (+ (id x) 1)))))))       (env (named-env driver       (chp
        (sequence (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (assign (id i) 0) (do
          (#t (nondet-if
                ((< (id i) 5)
                  (sequence (send (id L) (id i)) (recv-discard (id R)) (assign (id i) (+ (id i) 1)))))))))))))))
