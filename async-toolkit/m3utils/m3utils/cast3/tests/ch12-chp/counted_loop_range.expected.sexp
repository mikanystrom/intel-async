(cast3-file
  (interface "CountedLoopRange"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "CountedLoopRange" (exports "CountedLoopRange")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id sum) (integer #f #f 8 ()) none)) (sequence (assign (id sum) 0) (sequential-loop i (range 2 5) (assign (id sum) (+ (id sum) 1))) (send (id R) (id sum)))))))))
