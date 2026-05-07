(cast3-file
  (interface "StressBitRange"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "StressBitRange" (exports "StressBitRange")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (assign (id x) 42) (send (id R) (bits (id x) 15 8)))))))))
