(cast3-file
  (interface "Buffer"
    (type-opaque T (process-type
        (port In - (integer #f #f 8 ()))
        (port Out + (integer #f #f 8 ())))))
  (interface "FastBuffer"
    (type-opaque T (process-type
        (port In - (integer #f #f 8 ()))
        (port Out + (integer #f #f 8 ())))))
  (module "Buffer" (exports "Buffer")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (do
          (#t (sequence (recv (id In) (id x)) (send (id Out) (id x)))))))))))
