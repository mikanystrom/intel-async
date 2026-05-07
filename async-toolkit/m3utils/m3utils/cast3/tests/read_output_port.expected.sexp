(cast3-file
  (interface "ReadOutput"
    (type-opaque T (process-type
        (port R + (integer #f #f 8 (0 255))))))
  (module "ReadOutput" (exports "ReadOutput")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (recv (id R) (id x))))))))
