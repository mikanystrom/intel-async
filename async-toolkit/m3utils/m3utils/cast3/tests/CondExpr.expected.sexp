(cast3-file
  (interface "CondExpr"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "CondExpr" (exports "CondExpr")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (loop
          (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (seq (recv (id L) (id x)) (send (id R) (cond-expr (> (id x) 10) (id x) 0)))))))))))))
