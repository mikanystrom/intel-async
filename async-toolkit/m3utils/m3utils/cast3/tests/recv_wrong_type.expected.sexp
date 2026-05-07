(cast3-file
  (interface "RecvWrongType"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ())))))
  (module "RecvWrongType" (exports "RecvWrongType")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 16 ()) none)) (recv (id L) (id x))))))))
