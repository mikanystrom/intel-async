(cast3-file
  (interface "StressRecvOutput"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "StressRecvOutput" (exports "StressRecvOutput")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (recv (id R) (id x))))))))
