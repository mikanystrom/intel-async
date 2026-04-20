(cast3-file
  (interface "OpsBxor"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "OpsBxor" (exports "OpsBxor")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "b" (bits-type (int-lit 16))) (var-decl "c" (bits-type (int-lit 16))) (seq (assign (ident "a") (int-lit 255)) (assign (ident "b") (int-lit 170)) (assign (ident "c") (bit-xor (ident "a") (ident "b"))) (assign (ident "c") (bit-xor (ident "a") (ident "a"))) (assign (ident "c") (bit-xor (ident "a") (int-lit 0))) (assign (ident "c") (bit-xor (int-lit 65535) (ident "a"))) (send (ident "R") (ident "c"))))))))))
