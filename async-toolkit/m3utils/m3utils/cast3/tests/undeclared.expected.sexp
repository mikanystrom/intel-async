(cast3-file
  (module "Undeclared" (exports "Undeclared")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (assign (id x) (+ (id y) 1)))))))))
