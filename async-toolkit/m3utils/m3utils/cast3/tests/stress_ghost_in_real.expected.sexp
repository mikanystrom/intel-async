(cast3-file
  (interface "StressGhostReal"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "StressGhostReal" (exports "StressGhostReal")
    (reveal (id T) (process
      (chp
        (sequence (ghost-var-decl "g" (integer #f #f () ())) (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (ghost-assign (id g) 0) (ghost-assign (id g) (+ (id g) 1)) (assign (id x) (id g)) (send (id R) (id x)))))))))))
