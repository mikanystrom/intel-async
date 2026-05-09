(cast3-file
  (interface "ProcessRevealSubtype"
    (type-opaque Base (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcessRevealSubtype" (exports "ProcessRevealSubtype")
    (reveal (id Base) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (+ (id x) 1)))))))))))
