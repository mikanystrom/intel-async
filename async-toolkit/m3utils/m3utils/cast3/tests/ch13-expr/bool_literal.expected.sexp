(cast3-file
  (interface "BoolLiteral"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BoolLiteral" (exports "BoolLiteral")
    (reveal (id T) (process
      (chp
        (send (id R) (+ (apply (id b2i) #t) (apply (id b2i) #f))))))))
