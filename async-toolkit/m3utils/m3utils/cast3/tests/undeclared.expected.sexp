(cast3-file
  (module "Undeclared" (exports "Undeclared")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (assign (id x) (+ (id y) 1))))))))
