(cast3-file
  (interface "AssertOneArg"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AssertOneArg" (exports "AssertOneArg")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (eval (apply (id assert) #t)) (send (id R) (id x)))))))))
