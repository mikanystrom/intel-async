(cast3-file
  (interface "OpComparison"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (boolean #f)))))
  (module "OpComparison" (exports "OpComparison")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (send (id R) (== (id x) 0)) (send (id R) (!= (id x) 0)) (send (id R) (< (id x) 128)) (send (id R) (> (id x) 0)) (send (id R) (<= (id x) 255)) (send (id R) (>= (id x) 0)))))))))
