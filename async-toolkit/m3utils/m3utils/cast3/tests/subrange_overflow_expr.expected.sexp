(cast3-file
  (module "SubrangeExpr" (exports "SubrangeExpr")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (seq (assign (id x) (+ 200 100)) (skip)))))))))
