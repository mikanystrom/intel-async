(cast3-file
  (interface "ElabParLoop"
    (const-def "N" 8)
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 (0 255)))
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "ElabParLoop" (exports "ElabParLoop")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 8 (0 255))) (sequence (recv (id In) (id x)) (parallel-loop "i" (range 0 (- 4 1)) (send (id Out) (+ (id x) (id i))))))))))))
