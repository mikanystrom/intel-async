(cast3-file
  (interface "ReprDecode"
    (type-def state (enum-type idle running done))
    (type-def srep (represents-type (id state) (encoding-named ord)))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "ReprDecode" (exports "ReprDecode")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (id state) none)) (var1 (decl1 (id r) (id srep) none)) (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (id s) (val (& (id x) 3) (id state))) (assign (id r) (rep (id s) (id srep))) (send (id R) (apply (id ord) (id s))))))))))
