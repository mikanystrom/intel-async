(cast3-file
  (interface "BitwiseBool"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitwiseBool" (exports "BitwiseBool")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (seq (assign (ident "a") (bool-lit #t)) (assign (ident "b") (bool-lit #f)) (send (ident "R") (add (add (add (call "b2i" (bit-and (ident "a") (ident "b"))) (mul (call "b2i" (bit-or (ident "a") (ident "b"))) (int-lit 2))) (mul (call "b2i" (bit-xor (ident "a") (ident "b"))) (int-lit 4))) (mul (call "b2i" (bit-not (ident "a"))) (int-lit 8))))))))))))
