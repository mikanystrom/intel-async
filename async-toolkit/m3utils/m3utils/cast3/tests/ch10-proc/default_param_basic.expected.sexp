(cast3-file
  (interface "DefaultParam"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "DefaultParam" (exports "DefaultParam")
    (func-def add
      (formals (formal "x" - (integer #f #f 8 (0 255))) (formal "y" - (integer #f #f 8 (0 255)) 1))
      (integer #f #f 8 (0 255))
      (assign (id add) (+ (id x) (id y))))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id v) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id v)) (send (id R) (apply (id add) (id v) 2)) (recv (id L) (id v)) (send (id R) (apply (id add) (id v))))))))))
