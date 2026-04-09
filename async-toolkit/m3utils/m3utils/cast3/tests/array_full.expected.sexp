(cast3-file
  (interface "ArrayFull"
    (const-def "N" (int-lit 4))
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "schedule" (array-type (int-lit 0) (sub (ident "N") (int-lit 1)) (named-type "word")))
    (const-def "INIT" (anon-array (hex-lit 1779033703) (hex-lit 3144134277) (hex-lit 1013904242) (hex-lit 2773480762)))
    (type-opaque "T" (process-type
        (port "In" - (named-type "schedule"))
        (port "Out" + (named-type "word")))))
  (module "ArrayFull" (exports "ArrayFull")
    (reveal "T" (process
      (chp
        (seq (var-decl "w" (named-type "schedule")) (var-decl "acc" (named-type "word")) (recv (ident "In") (ident "w")) (assign (ident "acc") (array-access (ident "w") (int-lit 0))) (assign (ident "acc") (add (ident "acc") (array-access (ident "w") (int-lit 1)))) (assign (ident "acc") (add (ident "acc") (array-access (ident "w") (int-lit 2)))) (assign (ident "acc") (add (ident "acc") (array-access (ident "w") (int-lit 3)))) (send (ident "Out") (ident "acc"))))))))
