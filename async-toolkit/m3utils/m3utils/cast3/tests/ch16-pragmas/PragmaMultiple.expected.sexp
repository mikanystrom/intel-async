(cast3-file
  (interface "PragmaMultiple"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port M - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "PragmaMultiple" (exports "PragmaMultiple")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id b) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (parallel (recv (id L) (id a)) (recv (id M) (id b))) (pragma schedule_together ((id L) (id M))) (pragma max_cycles (2)) (send (id R) (+ (id a) (id b))))))))))))
