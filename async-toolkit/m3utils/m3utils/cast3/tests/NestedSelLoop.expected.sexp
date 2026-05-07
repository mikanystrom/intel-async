(cast3-file
  (interface "NestedSelLoop"
    (type-opaque "T" (process-type
        (port "Cmd" - (integer #f #f 2 (0 3)))
        (port "Data" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "NestedSelLoop" (exports "NestedSelLoop")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id cmd) (integer #f #f 2 (0 3)) none)) (var1 (decl1 (id x) (integer #f #f 8 (0 255)) none)) (var1 (decl1 (id acc) (integer #f #f 8 (0 255)) none)) (sequence (assign (id acc) 0) (do
          (sequence (recv (id Cmd) (id cmd)) (nondet-if
                ((== (id cmd) 0)
                  (sequence (recv (id Data) (id x)) (assign (id acc) (+ (id acc) (id x)))))
                (else
                  skip)))))))))))
