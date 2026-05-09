(cast3-file
  (interface "PrecExpPostfix"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "PrecExpPostfix" (exports "PrecExpPostfix")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 3) (integer #f #f 16 ())) none)) (sequence (assign (array-access (id a) 0) 2) (assign (array-access (id a) 1) 3) (assign (array-access (id a) 2) 4) (assign (array-access (id a) 3) 5) (send (id R) (** (array-access (id a) 0) 3)))))))))
