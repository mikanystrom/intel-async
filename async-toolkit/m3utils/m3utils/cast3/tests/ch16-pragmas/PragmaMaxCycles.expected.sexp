(cast3-file
  (interface "PragmaMaxCycles"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "PragmaMaxCycles" (exports "PragmaMaxCycles")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (pragma max_cycles (3)) (send (id R) (+ (id x) 1)))))))))))
