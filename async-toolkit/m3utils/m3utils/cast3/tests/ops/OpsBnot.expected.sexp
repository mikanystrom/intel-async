(cast3-file
  (interface "OpsBnot"
    (type-opaque T (process-type
        (port R + (integer #f #f 16 ())))))
  (module "OpsBnot" (exports "OpsBnot")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (integer #f #f 16 ()) none)) (var1 (decl1 (id c) (integer #f #f 16 ()) none)) (sequence (assign (id a) 255) (assign (id c) (not (id a))) (assign (id c) (not 0)) (assign (id c) (not (not (id a)))) (send (id R) (id c)))))))))
