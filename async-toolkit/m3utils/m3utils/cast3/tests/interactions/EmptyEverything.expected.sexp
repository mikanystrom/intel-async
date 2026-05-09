(cast3-file
  (interface "EmptyEverything"
    (type-def empty_rec (record-type))
    (type-def empty_enum (enum-type))
    (type-opaque T (process-type
        (port L - (integer #f #f 8 (0 255)))
        (port R + (integer #f #f 8 (0 255))))))
  (module "EmptyEverything" (exports "EmptyEverything")
    (reveal (id T) (process
      (chp
        skip)))))
