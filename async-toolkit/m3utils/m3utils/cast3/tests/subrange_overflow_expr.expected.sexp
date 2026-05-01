(cast3-file
  (module "SubrangeExpr" (exports "SubrangeExpr")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (assign (id x) (+ 200 100)) skip))))))))
