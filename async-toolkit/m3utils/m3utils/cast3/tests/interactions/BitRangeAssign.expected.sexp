(cast3-file
  (interface "BitRangeAssign"
    (type-opaque T (process-type
        (port L - (integer #f #f 4 ()))
        (port R + (integer #f #f 8 ())))))
  (module "BitRangeAssign" (exports "BitRangeAssign")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (assign (id x) 0) (var1 (decl1 (id nibble) (integer #f #f 4 ()) none)) (do
          (#t (sequence (recv (id L) (id nibble)) (assign (bits (id x) 3 0) (id nibble)) (assign (bits (id x) 7 4) (id nibble)) (send (id R) (id x)))))))))))
