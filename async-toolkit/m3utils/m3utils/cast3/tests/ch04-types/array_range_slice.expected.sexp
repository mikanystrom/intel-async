(cast3-file
  (interface "ArraySlice"
    (type-opaque T (process-type
        (port R + (integer #f #f 32 ())))))
  (module "ArraySlice" (exports "ArraySlice")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 7) (integer #f #f 32 ())) none)) (var1 (decl1 (id b) (array-type (subrange-type 0 3) (integer #f #f 32 ())) none)) (assign (id b) (array-slice (id a) 2 5))))))))
