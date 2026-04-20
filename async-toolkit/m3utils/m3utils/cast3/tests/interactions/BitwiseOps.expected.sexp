(cast3-file
  (interface "BitwiseOps"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 8))))))
  (module "BitwiseOps" (exports "BitwiseOps")
    (reveal "(ident "T")" (process
      (chp
        (chp-block (seq (var-decl-init "a" (bits-type (int-lit 8)) (hex-lit 170)) (var-decl-init "b" (bits-type (int-lit 8)) (hex-lit 85)) (seq (send (ident "R") (bit-and (ident "a") (ident "b"))) (send (ident "R") (bit-or (ident "a") (ident "b"))) (send (ident "R") (bit-xor (ident "a") (ident "b"))) (send (ident "R") (bit-not (ident "a")))))))))))
