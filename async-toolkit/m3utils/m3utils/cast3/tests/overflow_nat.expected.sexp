(cast3-file
  (module "Overflow" (exports "Overflow")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 7 (0 99)) none)) (assign (id n) 100) skip))))))
