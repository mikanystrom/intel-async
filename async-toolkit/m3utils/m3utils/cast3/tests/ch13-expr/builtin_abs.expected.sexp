(cast3-file
  (interface "BuiltinAbs"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BuiltinAbs" (exports "BuiltinAbs")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #t () ((- 128) 127)) none)) (var1 (decl1 (id y) (integer #f #f 8 ()) none)) (sequence (assign (id x) (- 42)) (assign (id y) (apply (id abs) (id x))) (send (id R) (id y)))))))))
