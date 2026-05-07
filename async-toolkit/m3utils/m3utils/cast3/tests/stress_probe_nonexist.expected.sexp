(cast3-file
  (interface "StressProbeNone"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "StressProbeNone" (exports "StressProbeNone")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (nondet-if
                (guard (probe (id Z))
                  (sequence (recv (id Z) (id x)) (send (id R) (id x))))
                (else
                  skip)))))))))
