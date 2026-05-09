(cast3-file
  (interface "UnaryOps"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "UnaryOps" (exports "UnaryOps")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (send (id R) (+ (+ (+ (pos (id x)) (- 1)) (not 0)) 2)))))))))
