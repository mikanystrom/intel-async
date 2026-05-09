(cast3-file
  (interface "ClosureWrite"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ClosureWrite" (exports "ClosureWrite")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id count) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id v) (integer #f #f 8 (0 255)) none)) (sequence (assign (id count) 0) (do
          (#t (sequence (recv (id L) (id v)) (assign (id count) (+ (id count) 1)) (send (id R) (id count))))))))))))
