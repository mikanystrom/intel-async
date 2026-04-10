(cast3-file
  (interface "ArrayOps"
    (const-def "N" (int-lit 4))
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "schedule" (array-type (int-lit 0) (sub (ident "N") (int-lit 1)) (named-type "word")))
    (const-def "K0" (hex-lit 1116352408))
    (type-opaque "T" (process-type
        (port "W" - (named-type "schedule"))
        (port "Sum" + (named-type "word")))))
  (module "ArrayOps" (exports "ArrayOps")
    (reveal "T" (process
      (chp
        (seq (var-decl "w" (named-type "schedule")) (var-decl "acc" (named-type "word")) (recv (ident "W") (ident "w")) (assign (ident "acc") (array-access (ident "w") (int-lit 0))) (assign (ident "acc") (add (add (add (ident "acc") (array-access (ident "w") (int-lit 1))) (array-access (ident "w") (int-lit 2))) (array-access (ident "w") (int-lit 3)))) (send (ident "Sum") (ident "acc"))))))))
