(cast3-file
  (interface "SimpleIf"
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "SimpleIf" (exports "SimpleIf")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id y) (integer #f #f 8 (0 255)) none)) (assign (id y) 0) (do
          (sequence (recv (id L) (id x)) (if
                ((> (id x) 100)
                  (assign (id y) (id x)))
          (else skip)) (send (id R) (id y))))))))))
