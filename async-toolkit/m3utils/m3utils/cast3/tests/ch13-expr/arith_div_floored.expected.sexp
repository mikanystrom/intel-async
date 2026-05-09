(cast3-file
  (interface "ArithDivFloored"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "ArithDivFloored" (exports "ArithDivFloored")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (integer #f #f 16 ()) none)) (sequence (assign (id r) (floored-div 7 2)) (send (id R) (id r)))))))))
