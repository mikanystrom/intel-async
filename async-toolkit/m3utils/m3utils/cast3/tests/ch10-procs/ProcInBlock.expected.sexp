(cast3-file
  (interface "ProcInBlock"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcInBlock" (exports "ProcInBlock")
    (func-def scale
      (formals (formal "v" - (integer #f #f () ())))
      (integer #f #f () ())
      (assign (id scale) (* (id v) 3)))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (send (id R) (apply (id scale) (id x))))))))))
