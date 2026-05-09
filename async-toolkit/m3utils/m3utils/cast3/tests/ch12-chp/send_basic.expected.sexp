(cast3-file
  (interface "SendBasic"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "SendBasic" (exports "SendBasic")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (post-inc (id x)) (send (id R) (id x)))))))))
