(cast3-file
  (interface "ArrayFull"
    (const-def "N" 4)
    (type-def "word" (integer #f #f 32 ()))
    (type-def "schedule" (array-type (subrange-type 0 (- (id N) 1)) (id word)))
    (const-def "INIT0" 1779033703)
    (type-opaque "T" (process-type
        (port "In" - (id schedule))
        (port "Out" + (id word)))))
  (module "ArrayFull" (exports "ArrayFull")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "w" (id schedule)) (var-decl "acc" (id word)) (sequence (recv (id In) (id w)) (assign (id acc) (array-access (id w) 0)) (assign (id acc) (+ (id acc) (array-access (id w) 1))) (assign (id acc) (+ (id acc) (array-access (id w) 2))) (assign (id acc) (+ (id acc) (array-access (id w) 3))) (send (id Out) (id acc))))))))))
