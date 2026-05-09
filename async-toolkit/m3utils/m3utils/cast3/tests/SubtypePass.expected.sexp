(cast3-file
  (interface "SubtypePass"
    (type-opaque T (process-type
        (port L - (integer #f #f 7 (0 99)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "SubtypePass" (exports "SubtypePass")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f 7 (0 99)) none)) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
