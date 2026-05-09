(cast3-file
  (interface "AssertTwoArg"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AssertTwoArg" (exports "AssertTwoArg")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (eval (apply (id assert) #t "overflow")) (send (id R) (id x)))))))))
