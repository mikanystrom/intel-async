(cast3-file
  (interface "TypeAlias"
    (type-def "byte" (integer #f #f 8 (0 255)))
    (type-def "word" (integer #f #f 32 ()))
    (type-def "addr" (integer #f #f 16 (0 65535)))
    (type-def "flag" (boolean #f))
    (type-opaque "T" (process-type
        (port "A" - (id byte))
        (port "W" + (id word)))))
  (module "TypeAlias" (exports "TypeAlias")
    (reveal (id T) (process
      (chp
        (sequence (var1 (decl1 (id a) (id byte) none)) (var1 (decl1 (id w) (id word) none)) (var1 (decl1 (id f) (id flag) none)) (sequence (assign (id f) #t) (do
          (sequence (recv (id A) (id a)) (assign (id w) (id a)) (nondet-if
                ((id f)
                  (send (id R) (id w)))))))))))))
