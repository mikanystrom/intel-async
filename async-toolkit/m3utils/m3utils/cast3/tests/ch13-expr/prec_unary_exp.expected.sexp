(cast3-file
  (interface "PrecUnaryExp"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "PrecUnaryExp" (exports "PrecUnaryExp")
    (reveal (id T) (process
      (chp
        (send (id R) (+ (- (** 2 3)) 12)))))))
