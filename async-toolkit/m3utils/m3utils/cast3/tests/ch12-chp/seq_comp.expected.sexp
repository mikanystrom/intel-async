(cast3-file
  (interface "SeqComp"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "SeqComp" (exports "SeqComp")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id y) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (id y) (id x)) (post-inc (id y)) (send (id R) (id y)))))))))
