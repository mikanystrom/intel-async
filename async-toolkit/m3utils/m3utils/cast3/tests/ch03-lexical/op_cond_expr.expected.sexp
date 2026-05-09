(cast3-file
  (interface "OpCondExpr"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "OpCondExpr" (exports "OpCondExpr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id L) (id x)) (send (id R) (cond-expr (> (id x) 100) 100 (id x))))))))))
