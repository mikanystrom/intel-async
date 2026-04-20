(cast3-file
  (interface "BitwiseInt"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitwiseInt" (exports "BitwiseInt")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "r" (bits-type (int-lit 8))) (seq (assign (ident "r") (bit-and (hex-lit 170) (hex-lit 15))) (assign (ident "r") (bit-or (ident "r") (hex-lit 80))) (assign (ident "r") (bit-xor (ident "r") (hex-lit 255))) (assign (ident "r") (bit-not (ident "r"))) (send (ident "R") (ident "r"))))))))))
