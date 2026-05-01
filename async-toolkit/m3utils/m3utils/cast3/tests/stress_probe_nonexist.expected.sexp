(cast3-file
  (interface "StressProbeNone"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 ()))
        (port "R" + (integer #f #f 8 ())))))
  (module "StressProbeNone" (exports "StressProbeNone")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 ())) (loop
          (sel
                (guard (probe (id Z))
                  (seq (recv (id Z) (id x)) (send (id R) (id x))))
                (else-guard
                  (skip)))))))))))
