(cast3-file
  (interface "ProcModLevel"
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 8))))))
  (module "ProcModLevel" (exports "ProcModLevel")
    (func-def "bits_needed"
      (formals (formal "n" - (nat-unbounded)))
      (nat-unbounded)
      (assign (ident "bits_needed") (call "log2" (ident "n"))))
    (const-def "WIDTH" (call "bits_needed" (int-lit 256)))
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (ident "WIDTH")))))))
