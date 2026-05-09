(cast3-file
  (interface "CondExprRT"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "CondExprRT" (exports "CondExprRT")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id x) (cond-expr (> 3 2) 42 0)) (eval (apply (id print) (id x))) (assign (id x) (cond-expr (> 1 5) 99 7)) (eval (apply (id print) (id x))))))))))
