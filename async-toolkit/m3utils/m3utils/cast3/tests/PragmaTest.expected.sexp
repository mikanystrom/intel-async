(cast3-file
  (interface "PragmaTest"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port M - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "PragmaTest" (exports "PragmaTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id y) (integer #f #f 8 ()) none)) (var1 (decl1 (id tmp) (integer #f #f 8 ()) none)) (do
          (#t (sequence (pragma schedule_together ((id L) (id M))) (parallel (recv (id L) (id x)) (recv (id M) (id y))) (pragma max_cycles (2)) (assign (id tmp) (id x)) (assign (id tmp) (+ (id tmp) (id y))) (send (id R) (id tmp)))))))))))
