(cast3-file
  (interface "CondExprNested"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "CondExprNested" (exports "CondExprNested")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (cond-expr (< (id x) 10) 0 (cond-expr (< (id x) 100) 1 2))))))))))))
