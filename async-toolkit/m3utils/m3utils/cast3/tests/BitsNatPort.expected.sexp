(cast3-file
  (interface "BitsNatPort"
    (type-opaque T (process-type
        (port A - (integer #f #f 8 ()))
        (port R + (integer #f #f 8 (0 255))))))
  (module "BitsNatPort" (exports "BitsNatPort")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (sequence (recv (id A) (id x)) (assign (id y) (id x)) (send (id R) (id y)))))))))
