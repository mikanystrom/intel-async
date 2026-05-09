(cast3-file
  (interface "ReprConversion"
    (type-def color (enum-type red green blue))
    (type-def color_enc (represents-type (id color) (encoding-named ord)))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "ReprConversion" (exports "ReprConversion")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color) none)) (var1 (decl1 (id e) (id color_enc) none)) (var1 (decl1 (id raw) (integer #f #f 8 ()) none)) (sequence (assign (id c) (member-access (id color) green)) (assign (id e) (rep (id c) (id color_enc))) (assign (id c) (abstract (id e))) (assign (id c) (decode (id raw) (id color))) (send (id R) (apply (id ord) (id c))))))))))
