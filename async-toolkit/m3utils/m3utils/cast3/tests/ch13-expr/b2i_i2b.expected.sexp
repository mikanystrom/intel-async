(cast3-file
  (interface "B2iI2b"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "B2iI2b" (exports "B2iI2b")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id f) (boolean #f) none)) (sequence (recv (id L) (id x)) (assign (id f) (apply (id i2b) (id x))) (send (id R) (+ (apply (id b2i) (id f)) (apply (id b2i) #t))))))))))
