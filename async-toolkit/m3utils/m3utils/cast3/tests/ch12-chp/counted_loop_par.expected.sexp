(cast3-file
  (interface "CountedLoopPar"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "CountedLoopPar" (exports "CountedLoopPar")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (array-type (subrange-type 0 3) (integer #f #f 8 ())) none)) (sequence (parallel-loop i (range 0 (- 4 1)) (assign (array-access (id a) (id i)) 0)) (send (id R) (array-access (id a) 0)))))))))
