(cast3-file
  (interface "BlockInline"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "BlockInline" (exports "BlockInline")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (sequence (var1 (decl1 (id tmp) (integer #f #f 8 ()) none)) (sequence (assign (id tmp) (id x)) (post-inc (id tmp)) (send (id R) (id tmp)))))))))))
