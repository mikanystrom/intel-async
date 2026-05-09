(cast3-file
  (interface "CountedLoop"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "CountedLoop" (exports "CountedLoop")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id sum) (integer #f #f 8 (0 255)) none)) (assign (id sum) 0) (sequence (sequential-loop i (range 0 (- 10 1)) (assign (id sum) (+ (id sum) 1))) (send (id R) (id sum)))))))))
