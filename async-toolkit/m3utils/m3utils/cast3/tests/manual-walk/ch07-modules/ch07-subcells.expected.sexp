(cast3-file
  (interface "Sub"
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "Sub" (exports "Sub")
    (reveal (id T) (process
      (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))
      (subcells
        (chan-decl mid (slack 1)))))))
