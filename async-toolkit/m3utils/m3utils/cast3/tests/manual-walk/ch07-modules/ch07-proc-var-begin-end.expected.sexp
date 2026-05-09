(cast3-file
  (interface "ProcVarBegin"
    (func-forward compute
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ()))
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ProcVarBegin" (exports "ProcVarBegin")
    (func-def compute
      (formals (formal "x" - (integer #f #f () ())))
      (integer #f #f () ())
      (sequence (var1 (decl1 (id temp) (integer #f #f () ()) none)) (sequence (assign (id temp) (* (id x) 2)) (assign (id compute) (id temp)))))
    (reveal (id T) (process
      (process-type
        (port R + (integer #f #f 8 (0 255))))
      (chp
        (send (id R) (apply (id compute) 21)))))))
