(cast3-file
  (interface "BaseLiterals"
    (const-def "HEX" 255)
    (const-def "BIN" 10)
    (const-def "OCT" 127)
    (const-def "B36" 1295)
    (const-def "ALT_HEX" 57005)
    (const-def "LOWER" 255)
    (const-def "MIX" 171)
    (type-opaque "T" (process-type
        (port "R" + (integer #f #f 16 (0 65535))))))
  (module "BaseLiterals" (exports "BaseLiterals")
    (reveal (id T) (process
      (chp
        (send (id R) 255))))))
