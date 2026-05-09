(cast3-file
  (interface "AssignArray"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AssignArray" (exports "AssignArray")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id mem) (array-type (subrange-type 0 3) (integer #f #f 8 ())) none)) (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (array-access (id mem) 0) (id x)) (send (id R) (array-access (id mem) 0)))))))))
