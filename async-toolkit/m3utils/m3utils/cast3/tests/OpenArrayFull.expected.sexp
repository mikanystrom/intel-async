(cast3-file
  (interface "OpenArrayFull"
    (func-def "sum_open"
      (formals (formal "a" - (open-array-type (integer #f #f 32 (0 4294967295)))))
      (integer #f #f 64 ())
      (sequence (var1 (decl1 (id s) (integer #f #f 64 ()) none)) (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (sequence (assign (id s) 0) (assign (id i) 0) (sequential-loop "k" (range 0 (- 5 1)) (sequence (assign (id s) (+ (id s) (array-access (id a) (id i)))) (assign (id i) (+ (id i) 1)))) (assign (id sum_open) (id s)))))
    (func-def "sum_open_2d"
      (formals (formal "a" - (open-array-type (array-type (subrange-type 0 7) (integer #f #f 16 (0 65535))))))
      (integer #f #f 32 (0 4294967295))
      (sequence (var1 (decl1 (id s) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id j) (integer #f #f 8 (0 255)) none)) (sequence (assign (id s) 0) (assign (id i) 0) (sequential-loop "r" (range 0 (- 3 1)) (sequence (assign (id j) 0) (sequential-loop "c" (range 0 (- 8 1)) (sequence (assign (id s) (+ (id s) (array-access (array-access (id a) (id i)) (id j)))) (assign (id j) (+ (id j) 1)))) (assign (id i) (+ (id i) 1)))) (assign (id sum_open_2d) (id s)))))
    (func-def "max_open"
      (formals (formal "a" - (open-array-type (integer #f #f 32 (0 4294967295)))))
      (integer #f #f 32 (0 4294967295))
      (sequence (var1 (decl1 (id m) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id i) (integer #f #f 8 (0 255)) none)) (sequence (assign (id m) 0) (assign (id i) 0) (sequential-loop "k" (range 0 (- 5 1)) (sequence (if
                ((> (array-access (id a) (id i)) (id m))
                  (assign (id m) (array-access (id a) (id i))))
                ((<= (array-access (id a) (id i)) (id m))
                  skip)) (assign (id i) (+ (id i) 1)))) (assign (id max_open) (id m)))))
    (type-opaque "T" (process-type
        (port "Total1D" + (integer #f #f 64 ()))
        (port "Total2D" + (integer #f #f 32 (0 4294967295)))
        (port "MaxVal" + (integer #f #f 32 (0 4294967295))))))
  (module "OpenArrayFull" (exports "OpenArrayFull")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id data1) (array-type (subrange-type 0 4) (integer #f #f 32 (0 4294967295))) none)) (var1 (decl1 (id total) (integer #f #f 64 ()) none)) (var1 (decl1 (id matrix) (array-type (subrange-type 0 2) (array-type (subrange-type 0 7) (integer #f #f 16 (0 65535)))) none)) (var1 (decl1 (id total2d) (integer #f #f 32 (0 4294967295)) none)) (var1 (decl1 (id mx) (integer #f #f 32 (0 4294967295)) none)) (sequence (assign (array-access (id data1) 0) 10) (assign (array-access (id data1) 1) 20) (assign (array-access (id data1) 2) 30) (assign (array-access (id data1) 3) 40) (assign (array-access (id data1) 4) 50) (assign (id total) (apply (id sum_open) (id data1))) (send (id Total1D) (id total)) (sequential-loop "i" (range 0 (- 3 1)) (sequential-loop "j" (range 0 (- 8 1)) (assign (array-access (array-access (id matrix) (id i)) (id j)) (+ (* (id i) 8) (id j))))) (assign (id total2d) (apply (id sum_open_2d) (id matrix))) (send (id Total2D) (id total2d)) (assign (id mx) (apply (id max_open) (id data1))) (send (id MaxVal) (id mx)))))))))
