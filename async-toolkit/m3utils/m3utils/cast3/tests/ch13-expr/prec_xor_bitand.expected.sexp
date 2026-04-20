(cast3-file
  (interface "PrecXorBitand"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "PrecXorBitand" (exports "PrecXorBitand")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (seq (recv (ident "L") (ident "x")) (send (ident "R") (bit-xor (ident "x") (bit-and (hex-lit 255) (hex-lit 15))))))))))))
