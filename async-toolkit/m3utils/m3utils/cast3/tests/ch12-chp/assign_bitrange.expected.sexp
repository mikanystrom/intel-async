(cast3-file
  (interface "AssignBitrange"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "AssignBitrange" (exports "AssignBitrange")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (assign (bit-range (ident "x") (int-lit 3) (int-lit 0)) (int-lit 0)) (send (ident "R") (ident "x"))))))))))
