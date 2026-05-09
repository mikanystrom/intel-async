(cast3-file
  (interface "EnvBlock"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "EnvBlock" (exports "EnvBlock")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (#t (sequence (recv (id L) (id x)) (post-inc (id x)) (send (id R) (id x)))))))       (env (named-env driver       (chp
        (sequence (send (id R) 42) (recv-discard (id L)) (eval (apply (id print) "done"))))))))))
