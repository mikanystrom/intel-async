(cast3-file
  (interface "PrecBitorXor"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PrecBitorXor" (exports "PrecBitorXor")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (bit-or (ident "x") (bit-xor (int-lit 1) (int-lit 3))))))))))))
