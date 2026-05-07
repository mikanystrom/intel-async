(cast3-file
  (interface "ErrRecvWrongType"
    (type-opaque T (process-type
        (port L - (integer #f #f 32 ())))))
  (module "ErrRecvWrongType" (exports "ErrRecvWrongType")
    (reveal (id T) (process
      (process-type
        (port L - (integer #f #f 32 ())))
      (chp
        (sequence (var1 (decl1 (id b) (boolean #f) none)) (recv (id L) (id b))))))))
