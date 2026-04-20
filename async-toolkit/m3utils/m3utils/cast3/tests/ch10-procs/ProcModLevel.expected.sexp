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
    (reveal "(ident "T")" (process
      (chp
        (send (ident "R") (ident "WIDTH")))))))
