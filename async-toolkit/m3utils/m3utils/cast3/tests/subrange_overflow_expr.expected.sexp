(cast3-file
  (module "SubrangeExpr" (exports "SubrangeExpr")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (assign (id x) (+ 200 100)) skip)))))))
