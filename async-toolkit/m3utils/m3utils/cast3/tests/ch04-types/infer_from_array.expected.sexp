(cast3-file
  (interface "InferFromArray"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "InferFromArray" (exports "InferFromArray")
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 ())))
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 3) (integer #f #f 8 ())) none)) (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (assign (array-access (id a) 0) 99) (assign (id x) (array-access (id a) 0)) (send (id R) (id x)))))))))
