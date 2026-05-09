(cast3-file
  (interface "RelCompare"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "RelCompare" (exports "RelCompare")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (send (id R) (+ (+ (+ (apply (id b2i) (< (id x) 10)) (* (apply (id b2i) (> (id x) 5)) 2)) (* (apply (id b2i) (<= (id x) 10)) 4)) (* (apply (id b2i) (>= (id x) 5)) 8))))))))))
