(cast3-file
  (interface "BitRangeAssign"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 4)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitRangeAssign" (exports "BitRangeAssign")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl-init "x" (bits-type (int-lit 8)) (int-lit 0)) (var-decl "nibble" (bits-type (int-lit 4))) (loop
          (seq (recv (ident "L") (ident "nibble")) (assign (bit-range (ident "x") (int-lit 3) (int-lit 0)) (ident "nibble")) (assign (bit-range (ident "x") (int-lit 7) (int-lit 4)) (ident "nibble")) (send (ident "R") (ident "x")))))))))))
