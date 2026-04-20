(cast3-file
  (interface "ArrayFull"
    (const-def "N" (int-lit 4))
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "schedule" (array-type (int-lit 0) (sub (ident "N") (int-lit 1)) (ident "word")))
    (const-def "INIT0" (hex-lit 1779033703))
    (type-opaque "T" (process-type
        (port "In" - (ident "schedule"))
        (port "Out" + (ident "word")))))
  (module "ArrayFull" (exports "ArrayFull")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "w" (ident "schedule")) (var-decl "acc" (ident "word")) (seq (recv (ident "In") (ident "w")) (assign (ident "acc") (array-access (ident "w") (int-lit 0))) (assign (ident "acc") (add (ident "acc") (array-access (ident "w") (int-lit 1)))) (assign (ident "acc") (add (ident "acc") (array-access (ident "w") (int-lit 2)))) (assign (ident "acc") (add (ident "acc") (array-access (ident "w") (int-lit 3)))) (send (ident "Out") (ident "acc"))))))))))
