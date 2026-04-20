(cast3-file
  (interface "OpsBor"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "OpsBor" (exports "OpsBor")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "b" (bits-type (int-lit 16))) (var-decl "c" (bits-type (int-lit 16))) (seq (assign (ident "a") (int-lit 240)) (assign (ident "b") (int-lit 15)) (assign (ident "c") (bit-or (ident "a") (ident "b"))) (assign (ident "c") (bit-or (ident "a") (int-lit 0))) (assign (ident "c") (bit-or (ident "a") (int-lit 65535))) (assign (ident "c") (bit-or (int-lit 170) (int-lit 85))) (send (ident "R") (ident "c"))))))))))
