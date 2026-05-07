(cast3-file
  (interface "ErrSendWrongType"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ErrSendWrongType" (exports "ErrSendWrongType")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id b) (boolean #f) none)) (sequence (assign (id b) #t) (send (id R) (id b)))))))))
