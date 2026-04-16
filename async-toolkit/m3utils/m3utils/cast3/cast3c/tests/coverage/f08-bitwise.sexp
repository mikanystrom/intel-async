(cast3-file
  (interface "F08Bitwise"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "F08Bitwise" (exports "F08Bitwise")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (assign (ident "x") (int-lit 170)) (assign (ident "x") (bit-and (ident "x") (int-lit 15))) (assign (ident "x") (bit-or (ident "x") (int-lit 48))) (assign (ident "x") (bit-xor (ident "x") (int-lit 5))) (assign (ident "x") (bit-not (ident "x"))) (send (ident "R") (ident "x"))))))))
