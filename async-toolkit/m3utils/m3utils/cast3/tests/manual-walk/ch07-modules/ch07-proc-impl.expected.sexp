(cast3-file
  (interface "ProcImpl"
    (func-forward dbl
      (formals (formal "x" - (integer #f #f 8 (0 255))))
      (integer #f #f 8 (0 255)))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcImpl" (exports "ProcImpl")
    (func-def dbl
      (formals (formal "x" - (integer #f #f 8 (0 255))))
      (integer #f #f 8 (0 255))
      (assign (id dbl) (+ (id x) (id x))))
    (reveal (id T) (process
      (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (send (id R) (apply (id dbl) (id x))))))))))
