(cast3-file
  (interface "OpenArrayTest"
    (func-def sum_array
      (formals (formal "a" - (open-array-type (integer #f #f 16 (0 65535)))) (formal "n" - (integer #f #f 8 (0 255))))
      (integer #f #f 32 (0 4294967295))
      (sequence (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (assign (id i) 0) (var1 (decl1 (id s) (integer #f #f 32 (0 4294967295)) none)) (assign (id s) 0) (assign (id sum_array) (id s))))
    (type-opaque T (process-type
        (port R + (integer #f #f 32 (0 4294967295))))))
  (module "OpenArrayTest" (exports "OpenArrayTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id fixed) (array-type (subrange-type 0 3) (integer #f #f 16 (0 65535))) none)) (var1 (decl1 (id total) (integer #f #f 32 (0 4294967295)) none)) (sequence (assign (array-access (id fixed) 0) 10) (assign (array-access (id fixed) 1) 20) (assign (array-access (id fixed) 2) 30) (assign (array-access (id fixed) 3) 40) (assign (id total) (apply (id sum_array) (id fixed) 4)) (send (id R) (id total)))))))))
