(cast3-file
  (interface "CountedLoopZero"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "CountedLoopZero" (exports "CountedLoopZero")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id sum) (integer #f #f 8 ()) none)) (sequence (assign (id sum) 42) (sequential-loop i (range 0 (- 0 1)) (assign (id sum) 0)) (send (id R) (id sum)))))))))
