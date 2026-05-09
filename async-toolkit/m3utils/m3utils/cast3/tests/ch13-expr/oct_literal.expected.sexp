(cast3-file
  (interface "OctLiteral"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "OctLiteral" (exports "OctLiteral")
    (reveal (id T) (process
      (chp
        (send (id R) 63))))))
