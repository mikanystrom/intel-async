(cast3-file
  (interface "BasedLiteral"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BasedLiteral" (exports "BasedLiteral")
    (reveal (id T) (process
      (chp
        (send (id R) 255))))))
