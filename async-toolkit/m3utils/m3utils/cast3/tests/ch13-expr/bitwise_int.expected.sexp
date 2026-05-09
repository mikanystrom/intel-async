(cast3-file
  (interface "BitwiseInt"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 ())))))
  (module "BitwiseInt" (exports "BitwiseInt")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id r) (integer #f #f 8 ()) none)) (sequence (assign (id r) (& 170 15)) (assign (id r) (| (id r) 80)) (assign (id r) (^ (id r) 255)) (assign (id r) (not (id r))) (send (id R) (id r)))))))))
