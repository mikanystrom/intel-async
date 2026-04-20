(cast3-file
  (interface "OpsShr"
    (type-opaque "T" (process-type
        (port "R" + (bits-type (int-lit 16))))))
  (module "OpsShr" (exports "OpsShr")
    (reveal (ident "T") (process
      (chp
        (chp-block (seq (var-decl "a" (bits-type (int-lit 16))) (var-decl "c" (bits-type (int-lit 16))) (seq (assign (ident "a") (int-lit 65280)) (assign (ident "c") (rshift (ident "a") (int-lit 1))) (assign (ident "c") (rshift (ident "a") (int-lit 4))) (assign (ident "c") (rshift (ident "a") (int-lit 8))) (assign (ident "c") (rshift (int-lit 61440) (int-lit 12))) (send (ident "R") (ident "c"))))))))))
