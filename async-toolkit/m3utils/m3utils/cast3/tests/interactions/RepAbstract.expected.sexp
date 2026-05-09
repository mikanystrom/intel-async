(cast3-file
  (interface "RepAbstract"
    (type-def color (enum-type red green blue))
    (type-def color_enc (represents-type (id color) (encoding-named onehot)))
    (type-opaque T (process-type
        (port L - (id color_enc))
        (port R + (id color)))))
  (module "RepAbstract" (exports "RepAbstract")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id c) (id color_enc) none)) (do
          (#t (sequence (recv (id L) (id c)) (send (id R) (abstract (id c))))))))))))
