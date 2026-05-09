(cast3-file
  (interface "NondetValue"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "NondetValue" (exports "NondetValue")
    (reveal (id T) (process
      (chp
        (send (id R) (nondet)))))))
