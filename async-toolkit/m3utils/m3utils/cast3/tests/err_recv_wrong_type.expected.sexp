(cast3-file
  (interface "ErrRecvWrongType"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 32 ())))))
  (module "ErrRecvWrongType" (exports "ErrRecvWrongType")
    (reveal (id T) (process
      (process-type
        (port "L" - (integer #f #f 32 ())))
      (chp
        (chp-block (sequence (var-decl "b" (boolean #f)) (recv (id L) (id b)))))))))
