(cast3-file
  (interface "ElabLoopChp"
    (const-def "N" 4)
    (type-opaque "T" (process-type
        (port "Out" + (integer #f #f 8 (0 255))))))
  (module "ElabLoopChp" (exports "ElabLoopChp")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "buf" (array-type (subrange-type 0 3) (integer #f #f 8 (0 255)))) (sequence (sequential-loop "i" (range 0 (- (id N) 1)) (assign (array-access (id buf) (id i)) (id i))) (sequential-loop "i" (range 0 (- (id N) 1)) (send (id Out) (array-access (id buf) (id i))))))))))))
