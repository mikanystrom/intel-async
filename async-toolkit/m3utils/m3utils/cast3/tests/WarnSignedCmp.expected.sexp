(cast3-file
  (interface "WarnSignedCmp"
    (type-opaque T (process-type
        (port R + (boolean #f)))))
  (module "WarnSignedCmp" (exports "WarnSignedCmp")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 ()) none)) (var1 (decl1 (id b) (integer #f #t 8 ()) none)) (sequence (assign (id a) 255) (assign (id b) 255) (send (id R) (== (id a) (id b))))))))))
