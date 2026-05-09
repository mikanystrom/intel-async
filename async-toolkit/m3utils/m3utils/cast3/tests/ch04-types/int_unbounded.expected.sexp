(cast3-file
  (interface "IntUnbounded"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "IntUnbounded" (exports "IntUnbounded")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #t () ()) none)) (sequence (assign (id x) (- 999999)) (send (id R) (+ (id x) 1000000)))))))))
