(cast3-file
  (interface "MultiProvider"
    (type-opaque T (process-type
        (port Out + (integer #f #f 8 (0 255))))))
  (module "MultiProvider" (exports "MultiProvider")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id n) (integer #f #f 8 (0 255)) none)) (sequence (assign (id n) 42) (send (id Out) (id n)))))))))
