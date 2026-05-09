(cast3-file
  (interface "BlockNested"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "BlockNested" (exports "BlockNested")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (sequence (assign (id a) (id x)) (sequence (var1 (decl1 (id b) (integer #f #f 8 ()) none)) (sequence (assign (id b) (id a)) (post-inc (id b)) (send (id R) (id b)))))))))))))
