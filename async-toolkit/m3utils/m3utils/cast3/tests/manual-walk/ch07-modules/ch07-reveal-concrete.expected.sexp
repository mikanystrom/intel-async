(cast3-file
  (interface "RevealConc"
    (type-def "word" (bits-type (int-lit 32)))
    (type-opaque "T" (process-type
        (port "R" + (ident "word")))))
  (module "RevealConc" (exports "RevealConc")
    (reveal (ident "T") (process
      (process-type
        (port "R" + (bits-type (int-lit 32))))
      (chp
        (send (ident "R") (int-lit 0)))))))
