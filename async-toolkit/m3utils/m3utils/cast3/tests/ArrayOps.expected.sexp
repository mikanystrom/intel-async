(cast3-file
  (interface "ArrayOps"
    (const-def "N" (int-lit 4))
    (type-def "word" (bits-type (int-lit 32)))
    (type-def "schedule" (array-type (int-lit 0) (sub (ident "N") (int-lit 1)) (ident "word")))
    (const-def "K0" (hex-lit 1116352408))
    (type-opaque "T" (process-type
        (port "W" - (ident "schedule"))
        (port "Sum" + (ident "word")))))
  (module "ArrayOps" (exports "ArrayOps")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (chp-block (seq (var-decl "w" (ident "schedule")) (var-decl "acc" (ident "word")) (seq (recv (ident "W") (ident "w")) (assign (ident "acc") (array-access (ident "w") (int-lit 0))) (assign (ident "acc") (add (add (add (ident "acc") (array-access (ident "w") (int-lit 1))) (array-access (ident "w") (int-lit 2))) (array-access (ident "w") (int-lit 3)))) (send (ident "Sum") (ident "acc"))))))))))
