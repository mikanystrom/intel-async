(cast3-file
  (interface "OpsBand"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "OpsBand" (exports "OpsBand")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "b" (bits-type (int-lit 16))) (var-decl "c" (bits-type (int-lit 16))) (seq (assign (ident "a") (int-lit 255)) (assign (ident "b") (int-lit 15)) (assign (ident "c") (bit-and (ident "a") (ident "b"))) (assign (ident "c") (bit-and (ident "a") (int-lit 0))) (assign (ident "c") (bit-and (ident "a") (int-lit 65535))) (assign (ident "c") (bit-and (int-lit 170) (int-lit 85))) (send (ident "R") (ident "c"))))))))))
