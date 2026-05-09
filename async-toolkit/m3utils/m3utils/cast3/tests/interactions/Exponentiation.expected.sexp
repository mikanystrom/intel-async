(cast3-file
  (interface "Exponentiation"
    (type-opaque T (process-type
        (port R + (integer #f #f () ())))))
  (module "Exponentiation" (exports "Exponentiation")
    (reveal (id T) (process
      (chp
        (sequence (send (id R) (** 2 (** 3 2))) (send (id R) (** 2 10))))))))
