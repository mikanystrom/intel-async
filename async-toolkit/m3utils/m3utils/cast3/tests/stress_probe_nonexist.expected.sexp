(cast3-file
  (interface "StressProbeNone"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "StressProbeNone" (exports "StressProbeNone")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (do
          (nondet-if
                (guard (probe (id Z))
                  (sequence (recv (id Z) (id x)) (send (id R) (id x))))
                (else
                  skip))))))))))
