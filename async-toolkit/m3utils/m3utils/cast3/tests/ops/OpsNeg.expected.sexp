(cast3-file
  (interface "OpsNeg"
    (type-opaque T (process-type
        (port R + (integer #f #t 16 (-32768 32767))))))
  (module "OpsNeg" (exports "OpsNeg")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #t 16 (-32768 32767)) none)) (var1 (decl1 (id c) (integer #f #t 16 (-32768 32767)) none)) (sequence (assign (id a) 42) (assign (id c) (- (id a))) (assign (id c) (- 42)) (assign (id c) (- (+ (id a) 1))) (assign (id c) (- (- (id a)))) (send (id R) (id c)))))))))
