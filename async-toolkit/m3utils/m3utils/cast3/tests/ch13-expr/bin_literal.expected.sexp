(cast3-file
  (interface "BinLiteral"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BinLiteral" (exports "BinLiteral")
    (reveal (id T) (process
      (chp
        (send (id R) 170))))))
