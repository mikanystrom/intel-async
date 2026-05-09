(cast3-file
  (interface "ArrayFixed"
    (type-opaque T (process-type
        (port R + (integer #f #f 32 ())))))
  (module "ArrayFixed" (exports "ArrayFixed")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id mem) (array-type (subrange-type 0 1023) (integer #f #f 32 ())) none)) (sequence (assign (array-access (id mem) 0) 3735928559) (send (id R) (array-access (id mem) 0)))))))))
