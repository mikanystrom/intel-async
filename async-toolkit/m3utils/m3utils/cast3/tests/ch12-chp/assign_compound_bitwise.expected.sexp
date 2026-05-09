(cast3-file
  (interface "AssignCompoundBitwise"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AssignCompoundBitwise" (exports "AssignCompoundBitwise")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (id x) (& (id x) 240)) (assign (id x) (| (id x) 1)) (assign (id x) (^ (id x) 255)) (send (id R) (id x)))))))))
