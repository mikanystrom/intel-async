(cast3-file
  (interface "VoidProcCall"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "VoidProcCall" (exports "VoidProcCall")
    (func-def add_to
      (formals (formal "v" - (integer #f #f 8 ())) (formal "dst" - (integer #f #f 8 ())))
      (integer #f #f 8 ())
      (assign (id add_to) (+ (id v) (id dst))))
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id y) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (id y) 10) (apply (id add_to) (id x) (id y)) (send (id R) (id y)))))))))
