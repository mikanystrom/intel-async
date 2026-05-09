(cast3-file
  (interface "PackUnpack"
    (type-def fields (record-type
        (field "a" (integer #f #f 4 ()))
        (field "b" (integer #f #f 4 ()))))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "PackUnpack" (exports "PackUnpack")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id f) (id fields) none)) (var1 (decl1 (id w) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id w)) (assign (id f) (unpack (id w) (id fields))) (assign (member-access (id f) a) (+ (member-access (id f) a) 1)) (send (id R) (apply (id pack) (id f))))))))))
