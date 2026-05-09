(cast3-file
  (interface "PrintInteger"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "PrintInteger" (exports "PrintInteger")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (eval (apply (id print) (id x))) (send (id R) (id x)))))))))
