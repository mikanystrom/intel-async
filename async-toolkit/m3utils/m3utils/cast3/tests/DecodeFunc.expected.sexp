(cast3-file
  (interface "DecodeFunc"
    (type-def op (enum-type nop add sub mul))
    (type-opaque T (process-type
        (port Raw - (integer #f #f 2 ()))
        (port Op + (id op)))))
  (module "DecodeFunc" (exports "DecodeFunc")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id raw) (integer #f #f 2 ()) none)) (var1 (decl1 (id o) (id op) none)) (do
          (#t (sequence (recv (id Raw) (id raw)) (assign (id o) (decode (id raw) (id op))) (send (id Op) (id o)))))))))))
