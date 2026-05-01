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
        (chp-block (seq (var-decl "a" (id byte)) (var-decl "w" (id word)) (var-decl "f" (id flag)) (seq (assign (id f) #t) (loop
          (seq (recv (id A) (id a)) (assign (id w) (id a)) (sel
                (guard (id f)
                  (send (id R) (id w))))))))))))))
