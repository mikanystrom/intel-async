(cast3-file
  (interface "Pipe"
    (type-opaque T (process-type
        (port L - (integer #f #f 16 ()))
        (port R + (integer #f #f 16 ())))))
  (module "Pipe" (exports "Pipe")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 16 ()) none)) (do
          (#t (sequence (recv (id L) (id x)) (send (id R) (id x)))))))))))
