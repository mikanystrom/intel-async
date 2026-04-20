(cast3-file
  (interface "BaseLiterals"
    (const-def "HEX" (int-lit 255))
    (const-def "BIN" (int-lit 10))
    (const-def "OCT" (int-lit 127))
    (const-def "B36" (int-lit 1295))
    (const-def "ALT_HEX" (hex-lit 57005))
    (const-def "LOWER" (int-lit 255))
    (const-def "MIX" (int-lit 171))
    (type-opaque "T" (process-type
        (port "R" + (nat-sugar-type (int-lit 16))))))
  (module "BaseLiterals" (exports "BaseLiterals")
<<<<<<< HEAD
    (reveal "(ident "T")" (process
=======
    (reveal (ident "T") (process
>>>>>>> origin/csp-decomposition
      (chp
        (send (ident "R") (int-lit 255)))))))
