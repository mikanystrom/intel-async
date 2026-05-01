(cast3-file
  (interface "StressRecvOutput"
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 8 ())))))
  (module "StressRecvOutput" (exports "StressRecvOutput")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 ())) (recv (id R) (id x)))))))))
