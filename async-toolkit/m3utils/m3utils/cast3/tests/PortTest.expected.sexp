(cast3-file
  (interface "PortTest"
    (type-opaque T (process-type
        (port DataIn - (integer #f #f 8 ()))
        (port DataOut + (integer #f #f 8 ()))
        (port Status + (boolean #f))
        (port Config - (integer #f #f 4 (0 15))))))
  (module "PortTest" (exports "PortTest")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (var1 (decl1 (id cfg) (integer #f #f 4 (0 15)) none)) (sequence (recv (id Config) (id cfg)) (do
          (#t (sequence (recv (id DataIn) (id x)) (send (id DataOut) (id x)) (send (id Status) #t)))))))))))
