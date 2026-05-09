(cast3-file
  (interface "ShortCircuit"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (boolean #f)))))
  (module "ShortCircuit" (exports "ShortCircuit")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (&& (> (id x) 0) (< (id x) 100))) (send (id R) (|| (== (id x) 0) (== (id x) 255))))))))))))
