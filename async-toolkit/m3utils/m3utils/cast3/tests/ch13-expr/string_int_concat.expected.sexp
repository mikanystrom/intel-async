(cast3-file
  (interface "StringIntConcat"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "StringIntConcat" (exports "StringIntConcat")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 8 ()) none)) (sequence (assign (id n) 42) (eval (apply (id print) (+ "value=" (id n)))) (send (id R) (id n)))))))))
