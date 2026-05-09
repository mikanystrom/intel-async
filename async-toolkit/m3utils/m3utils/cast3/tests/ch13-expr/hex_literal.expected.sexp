(cast3-file
  (interface "HexLiteral"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "HexLiteral" (exports "HexLiteral")
    (reveal (id T) (process
      (chp
        (send (id R) 255))))))
