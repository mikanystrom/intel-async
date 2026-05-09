(cast3-file
  (interface "ValExpr"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "ValExpr" (exports "ValExpr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id c) (id color) none)) (sequence (recv (id L) (id x)) (assign (id c) (val (& (id x) 3) (id color))) (send (id R) (apply (id ord) (id c))))))))))
