(cast3-file
  (interface "HexLiterals"
    (const-def "DEADBEEF" (hex-lit 3735928559))
    (const-def "BYTE_MASK" (hex-lit 255))
    (const-def "WORD_MASK" (hex-lit 4294967295))
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 32)))
        (port "R" + (bits-type (int-lit 32))))))
  (module "HexLiterals" (exports "HexLiterals")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 32))) (loop
          (seq (recv (ident "L") (ident "x")) (assign (ident "x") (bit-and (ident "x") (hex-lit 255))) (assign (ident "x") (bit-or (ident "x") (hex-lit 160))) (send (ident "R") (ident "x")))))))))))
