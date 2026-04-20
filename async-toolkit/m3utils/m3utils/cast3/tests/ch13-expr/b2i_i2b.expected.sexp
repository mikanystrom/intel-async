(cast3-file
  (interface "B2iI2b"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "B2iI2b" (exports "B2iI2b")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "f" (bool-type)) (seq (recv (ident "L") (ident "x")) (assign (ident "f") (call "i2b" (ident "x"))) (send (ident "R") (add (call "b2i" (ident "f")) (call "b2i" (bool-lit #t))))))))))))
