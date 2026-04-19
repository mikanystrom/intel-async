(cast3-file
  (interface "B2iI2b"
    (type-opaque "T" (process-type
        (port "L" - (bits-type (int-lit 8)))
        (port "R" + (bits-type (int-lit 8))))))
  (module "B2iI2b" (exports "B2iI2b")
    (reveal "T" (process
      (chp
        (seq (var-decl "x" (bits-type (int-lit 8))) (var-decl "f" (bool-type)) (chp-block (seq (recv (ident "L") (ident "x")) (assign (ident "f") (i2b (ident "x"))) (send (ident "R") (add (b2i (ident "f")) (b2i (bool-lit #t))))))))))))
