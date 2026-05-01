(cast3-file
  (interface "ArrayOps"
    (const-def "N" 4)
    (type-def "word" (integer #f #f 32 ()))
    (type-def "schedule" (array-type (subrange-type 0 (- (id N) 1)) (id word)))
    (const-def "K0" 1116352408)
    (type-opaque "T" (process-type
        (port "W" - (id schedule))
        (port "Sum" + (id word)))))
  (module "ArrayOps" (exports "ArrayOps")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "w" (id schedule)) (var-decl "acc" (id word)) (sequence (recv (id W) (id w)) (assign (id acc) (array-access (id w) 0)) (assign (id acc) (+ (+ (+ (id acc) (array-access (id w) 1)) (array-access (id w) 2)) (array-access (id w) 3))) (send (id Sum) (id acc))))))))))
