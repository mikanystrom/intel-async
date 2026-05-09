(cast3-file
  (interface "AbstractFn"
    (type-def color (enum-type red green blue))
    (type-def crep (represents-type (id color) (encoding-named ord)))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AbstractFn" (exports "AbstractFn")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color) none)) (var1 (decl1 (id r) (id crep) none)) (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (id c) (val (& (id x) 3) (id color))) (assign (id r) (rep (id c) (id crep))) (assign (id c) (abstract (id r))) (send (id R) (apply (id ord) (id c))))))))))
