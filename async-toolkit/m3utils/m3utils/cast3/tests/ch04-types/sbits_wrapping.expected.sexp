(cast3-file
  (interface "SbitsWrapping"
    (type-opaque T (process-type
        (port R + (integer #f #t 8 ())))))
  (module "SbitsWrapping" (exports "SbitsWrapping")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id s) (integer #f #t 8 ()) none)) (sequence (assign (id s) 200) (send (id R) (id s)))))))))
