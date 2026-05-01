(cast3-file
  (interface "ElabParLoop"
    (const-def "N" 8)
    (type-opaque "T" (process-type
        (port "In" - (integer #f #f 8 (0 255)))
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "ElabParLoop" (exports "ElabParLoop")
    (reveal (id T) (process
      (chp
        (chp-block (seq (var-decl "x" (integer #f #f 8 (0 255))) (seq (recv (id In) (id x)) (elab-par-loop "i" (range 0 (- 4 1)) (send (id Out) (+ (id x) (id i))))))))))))
