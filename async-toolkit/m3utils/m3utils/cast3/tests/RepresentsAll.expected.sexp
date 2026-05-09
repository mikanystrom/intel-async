(cast3-file
  (interface "RepresentsAll"
    (type-def state (enum-type idle fetch exec wb))
    (type-def s_onehot (represents-type (id state) (encoding-named onehot)))
    (type-def s_ord (represents-type (id state) (encoding-named ord)))
    (type-def s_gray (represents-type (id state) (encoding-named gray)))
    (type-def s_custom (represents-type (id state) (encoding-explicit (state.idle 0) (state.fetch 1) (state.exec 3) (state.wb 7))))
    (type-opaque T (process-type
        (port S - (id state))
        (port R + (integer #f #f 8 ())))))
  (module "RepresentsAll" (exports "RepresentsAll")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (id state) none)) (var1 (decl1 (id oh) (id s_onehot) none)) (var1 (decl1 (id o) (id s_ord) none)) (var1 (decl1 (id g) (id s_gray) none)) (var1 (decl1 (id c) (id s_custom) none)) (var1 (decl1 (id result) (integer #f #f 8 ()) none)) (do
          (#t (sequence (recv (id S) (id s)) (assign (id result) 0) (send (id R) (id result)))))))))))
