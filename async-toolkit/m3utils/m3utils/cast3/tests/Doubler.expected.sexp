(cast3-file
  (interface "Doubler"
    (type-opaque T (process-type
        (port In - (integer #f #f 8 (0 255)))
        (port Out + (integer #f #f 8 (0 255))))))
  (module "Doubler" (exports "Doubler")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (sequence (recv (id In) (id x)) (send (id Out) (+ (id x) (id x))))))))))
