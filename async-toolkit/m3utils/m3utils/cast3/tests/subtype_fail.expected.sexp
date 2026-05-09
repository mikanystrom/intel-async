(cast3-file
  (interface "SubtypeFail"
    (type-opaque T (process-type
        (port L - (integer #f #f 10 (0 999)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "SubtypeFail" (exports "SubtypeFail")
    (reveal (id T) (process
      (chp
        (do
          (#t (sequence (var1 (decl1 (id x) (integer #f #f 10 (0 999)) none)) (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
