(cast3-file
  (interface "PrecChain"
    (type-opaque T (process-type
        (port R + (integer #f #f () ())))))
  (module "PrecChain" (exports "PrecChain")
    (reveal (id T) (process
      (chp
        (send (id R) (+ (* (- (** (- 2) 3)) 4) 5)))))))
