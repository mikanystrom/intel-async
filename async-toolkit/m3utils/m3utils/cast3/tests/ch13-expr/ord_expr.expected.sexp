(cast3-file
  (interface "OrdExpr"
    (type-def color (enum-type red green blue))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "OrdExpr" (exports "OrdExpr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color) none)) (var1 (decl1 (id n) (integer #f #f 8 ()) none)) (sequence (assign (id c) (member-access (id color) green)) (assign (id n) (apply (id ord) (id c))) (send (id R) (id n)))))))))
