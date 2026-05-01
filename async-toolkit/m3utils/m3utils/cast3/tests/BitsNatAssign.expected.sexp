(cast3-file
  (module "BitsNatAssign" (exports "BitsNatAssign")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "a" (integer #f #f 16 ())) (var-decl "b" (integer #f #f 16 (0 65535))) (sequence (assign (id a) 42) (assign (id b) (id a))))))))))
