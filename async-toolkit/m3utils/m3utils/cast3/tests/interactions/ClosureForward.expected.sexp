(cast3-file
  (interface "ClosureForward"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ClosureForward" (exports "ClosureForward")
    (const-def BIAS 10)
    (const-def OFFSET 5)
    (func-def get_adjust
      (formals )
      (integer #f #f () ())
      (assign (id get_adjust) (+ (id BIAS) (id OFFSET))))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (+ (id x) (apply (id get_adjust)))))))))))))
