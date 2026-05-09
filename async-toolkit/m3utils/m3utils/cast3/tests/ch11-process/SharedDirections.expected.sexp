(cast3-file
  (interface "SharedDirections"
    (type-opaque Config (process-type
        (strap-port rdonly - (integer #f #f 8 (0 255)))
        (strap-port wronly - (integer #f #f 2 (0 3)))
        (strap-port rdwr - (integer #f #f 8 ())))))
  (module "SharedDirections" (exports "SharedDirections")
    (reveal (id Config) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 ()) none)) (sequence (assign (id x) (id rdonly)) (assign (id wronly) 1) (assign (id rdwr) (+ (id rdwr) 1)))))))))
