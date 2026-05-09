(cast3-file
  (interface "CountedLoopSeq"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "CountedLoopSeq" (exports "CountedLoopSeq")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id sum) (integer #f #f 8 ()) none)) (sequence (assign (id sum) 0) (sequential-loop i (range 0 (- 8 1)) (assign (id sum) (+ (id sum) 1))) (send (id R) (id sum)))))))))
