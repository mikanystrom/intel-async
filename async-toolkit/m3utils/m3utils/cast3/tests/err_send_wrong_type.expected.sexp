(cast3-file
  (interface "ErrSendWrongType"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "ErrSendWrongType" (exports "ErrSendWrongType")
    (reveal (id T) (process
      (process-type
        (port "R" + (integer #f #f 8 (0 255))))
      (chp
        (chp-block (sequence (var-decl "b" (boolean #f)) (sequence (assign (id b) #t) (send (id R) (id b))))))))))
