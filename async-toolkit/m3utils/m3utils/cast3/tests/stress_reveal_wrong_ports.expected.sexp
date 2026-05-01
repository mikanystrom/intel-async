(cast3-file
  (interface "StressRevealPorts"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "StressRevealPorts" (exports "StressRevealPorts")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 16 ())) (sequence (recv (id L) (id x)) (send (id R) (id x))))))))))
