(cast3-file
  (interface "ConstInChp"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ConstInChp" (exports "ConstInChp")
    (reveal (id T) (process
      (chp
        (sequence (const (id MASK) 15) (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (send (id R) (& (id x) (id MASK))))))))))
