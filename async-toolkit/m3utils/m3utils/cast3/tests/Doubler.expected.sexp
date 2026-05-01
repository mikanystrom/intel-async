(cast3-file
  (interface "Doubler"
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 (0 255)))
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "Doubler" (exports "Doubler")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id In) (id x)) (send (id Out) (+ (id x) (id x)))))))))))
