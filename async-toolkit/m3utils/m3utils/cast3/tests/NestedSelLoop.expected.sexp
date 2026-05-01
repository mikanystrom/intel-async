(cast3-file
  (interface "NestedSelLoop"
    (type-opaque "T" (process-type
        (port "Cmd" - (integer #f #f 2 (0 3)))
        (port "Data" - (integer #f #f 8 (0 255)))
        (port "R" + (integer #f #f 8 (0 255))))))
  (module "NestedSelLoop" (exports "NestedSelLoop")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "cmd" (integer #f #f 2 (0 3))) (var-decl "x" (integer #f #f 8 (0 255))) (var-decl "acc" (integer #f #f 8 (0 255))) (sequence (assign (id acc) 0) (do
          (sequence (recv (id Cmd) (id cmd)) (nondet-if
                (guard (== (id cmd) 0)
                  (sequence (recv (id Data) (id x)) (assign (id acc) (+ (id acc) (id x)))))
                (else
                  skip))))))))))))
