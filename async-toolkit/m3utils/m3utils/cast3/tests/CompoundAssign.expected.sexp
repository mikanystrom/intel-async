(cast3-file
  (interface "CompoundAssign"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 16 (0 65535))))))
  (module "CompoundAssign" (exports "CompoundAssign")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 16 (0 65535))) (sequence (assign (id x) 10) (assign (id x) (+ (id x) 1)) (assign (id x) (- (id x) 2)) (assign (id x) (* (id x) 3)) (assign (id x) (/ (id x) 4)) (assign (id x) (% (id x) 5)) (assign (id x) (& (id x) 6)) (assign (id x) (| (id x) 7)) (assign (id x) (^ (id x) 8)) (assign (id x) (<< (id x) 1)) (assign (id x) (>> (id x) 1)) (send (id R) (id x))))))))))
