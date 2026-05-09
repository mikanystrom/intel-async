(cast3-file
  (interface "AssignCompoundShift"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 ())))))
  (module "AssignCompoundShift" (exports "AssignCompoundShift")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (recv (id L) (id x)) (assign (id x) (<< (id x) 2)) (assign (id x) (>> (id x) 1)) (send (id R) (id x)))))))))
