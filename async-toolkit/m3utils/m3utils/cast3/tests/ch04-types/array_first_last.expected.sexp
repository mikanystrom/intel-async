(cast3-file
  (interface "ArrayFirstLast"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ArrayFirstLast" (exports "ArrayFirstLast")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 7) (integer #f #f 8 (0 255))) none)) (sequence (send (id R) (first (id a))) (send (id R) (last (id a))))))))))
