(cast3-file
  (interface "ExpOperator"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "ExpOperator" (exports "ExpOperator")
    (reveal (id T) (process
      (chp
        (send (id R) (** 2 10)))))))
