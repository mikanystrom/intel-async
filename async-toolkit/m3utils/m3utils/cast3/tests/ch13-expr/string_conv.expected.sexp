(cast3-file
  (interface "StringConvTest"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "StringConvTest" (exports "StringConvTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (string #f) none)) (sequence (assign (id s) (string-conv 42 8)) (eval (apply (id print) (id s))))))))))
