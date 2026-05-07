(cast3-file
  (module "BitsNatAssign" (exports "BitsNatAssign")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 ()) none)) (var1 (decl1 (id b) (integer #f #f 16 (0 65535)) none)) (sequence (assign (id a) 42) (assign (id b) (id a)))))))))
