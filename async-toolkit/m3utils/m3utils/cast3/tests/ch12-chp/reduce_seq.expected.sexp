(cast3-file
  (interface "ReduceSeq"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "ReduceSeq" (exports "ReduceSeq")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (assign (id x) 0) (sequential-loop i (range 0 (- 4 1)) (assign (id x) (+ (id x) 1))) (send (id R) (id x)))))))))
