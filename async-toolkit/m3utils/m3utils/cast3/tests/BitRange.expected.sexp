(cast3-file
  (interface "BitRange"
    (type-opaque T (process-type
        (port A - (integer #f #f 32 ()))
        (port Lo + (integer #f #f 8 ()))
        (port Hi + (integer #f #f 8 ())))))
  (module "BitRange" (exports "BitRange")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 32 ()) none)) (do
          (#t (sequence (recv (id A) (id x)) (send (id Lo) (bits (id x) 7 0)) (send (id Hi) (bits (id x) 31 24)))))))))))
