(cast3-file
  (interface "StressBoolNat"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "StressBoolNat" (exports "StressBoolNat")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "b" (boolean #f)) (seq (assign (id b) #t) (assign (id x) (id b)) (send (id R) (id x))))))))))
