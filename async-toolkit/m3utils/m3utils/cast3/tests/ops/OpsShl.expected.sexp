(cast3-file
  (interface "OpsShl"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "OpsShl" (exports "OpsShl")
    (reveal "T" (process
      (chp
        (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "c" (bits-type (int-lit 16))) (assign (ident "a") (int-lit 1)) (assign (ident "c") (lshift (ident "a") (int-lit 1))) (assign (ident "c") (lshift (ident "a") (int-lit 4))) (assign (ident "c") (lshift (ident "a") (int-lit 8))) (assign (ident "c") (lshift (int-lit 255) (int-lit 4))) (send (ident "R") (ident "c"))))))))
