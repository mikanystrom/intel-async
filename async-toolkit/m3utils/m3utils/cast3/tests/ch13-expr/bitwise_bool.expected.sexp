(cast3-file
  (interface "BitwiseBool"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitwiseBool" (exports "BitwiseBool")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bool-type)) (var-decl "b" (bool-type)) (chp-block (seq (assign (ident "a") (bool-lit #t)) (assign (ident "b") (bool-lit #f)) (send (ident "R") (add (add (add (b2i (bit-and (ident "a") (ident "b"))) (mul (b2i (bit-or (ident "a") (ident "b"))) (int-lit 2))) (mul (b2i (bit-xor (ident "a") (ident "b"))) (int-lit 4))) (mul (b2i (bit-not (ident "a"))) (int-lit 8))))))))))))
