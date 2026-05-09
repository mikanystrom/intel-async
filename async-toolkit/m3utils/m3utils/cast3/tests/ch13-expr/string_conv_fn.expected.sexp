(cast3-file
  (interface "StringConvFn"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "StringConvFn" (exports "StringConvFn")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (eval (apply (id print) (string-conv (id x) 16))) (send (id R) (id x)))))))))
