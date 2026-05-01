(cast3-file
  (interface "HexLiterals"
    (const-def "DEADBEEF" 3735928559)
    (const-def "BYTE_MASK" 255)
    (const-def "WORD_MASK" 4294967295)
    (type-opaque "T" (process-type
        (port "L" - (integer #f #f 32 ()))
        (port "R" + (integer #f #f 32 ())))))
  (module "HexLiterals" (exports "HexLiterals")
    (reveal (id T) (process
      (chp
        (chp-block (sequence (var-decl "x" (integer #f #f 32 ())) (do
          (sequence (recv (id L) (id x)) (assign (id x) (& (id x) 255)) (assign (id x) (| (id x) 160)) (send (id R) (id x)))))))))))
