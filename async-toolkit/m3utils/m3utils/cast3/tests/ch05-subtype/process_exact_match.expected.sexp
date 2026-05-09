(cast3-file
  (interface "ProcessExactMatch"
    (type-opaque Base (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessExactMatch" (exports "ProcessExactMatch")
    (reveal (id Base) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
