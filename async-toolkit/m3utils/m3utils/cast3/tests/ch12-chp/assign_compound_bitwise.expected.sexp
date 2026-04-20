(cast3-file
  (interface "AssignCompoundBitwise"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignCompoundBitwise" (exports "AssignCompoundBitwise")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (ident "x") (and (ident "x") (hex-lit 240))) (assign (ident "x") (or (ident "x") (hex-lit 1))) (assign (ident "x") (xor (ident "x") (hex-lit 255))) (send (ident "R") (ident "x"))))))))))
